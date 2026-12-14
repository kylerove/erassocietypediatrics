(function () {
  "use strict";

  document.documentElement.classList.add("js");

  var focusableSelector = [
    "a[href]",
    "button:not([disabled])",
    "input:not([disabled])",
    "select:not([disabled])",
    "textarea:not([disabled])",
    "summary",
    "[tabindex]:not([tabindex='-1'])"
  ].join(",");

  function toArray(value) {
    return Array.prototype.slice.call(value || []);
  }

  function uniqueElements(elements) {
    return elements.filter(function (element, index) {
      return elements.indexOf(element) === index;
    });
  }

  function normalizeText(value) {
    var text = String(value == null ? "" : value).toLocaleLowerCase();
    if (typeof text.normalize === "function") {
      text = text.normalize("NFD").replace(/[\u0300-\u036f]/g, "");
    }
    return text.replace(/\s+/g, " ").trim();
  }

  function toPlainText(value) {
    var source = String(value == null ? "" : value);
    if (!/[<&]/.test(source) || typeof window.DOMParser !== "function") {
      return source.replace(/\s+/g, " ").trim();
    }
    var parsed = new window.DOMParser().parseFromString(source, "text/html");
    return String(parsed.body.textContent || "").replace(/\s+/g, " ").trim();
  }

  function firstFocusable(container) {
    return container.querySelector("[autofocus], [data-initial-focus], " + focusableSelector);
  }

  function initSitePanels() {
    var desktop = typeof window.matchMedia === "function" ? window.matchMedia("(min-width: 992px)") : null;
    var toggles = toArray(document.querySelectorAll("[data-site-toggle][aria-controls], [data-nav-toggle][aria-controls]"));
    var entries = [];
    var openEntry = null;

    function isPersistent(entry) {
      return entry.responsiveNav && desktop && desktop.matches;
    }

    function updateToggle(entry, open) {
      entry.toggle.setAttribute("aria-expanded", open ? "true" : "false");
      var label = entry.toggle.querySelector("[data-open-label]");
      if (label) {
        label.textContent = open ? (label.getAttribute("data-close-label") || label.textContent) : (label.getAttribute("data-open-label") || label.textContent);
      }
      var icon = entry.toggle.querySelector(".fa-bars, .fa-xmark");
      if (icon) {
        icon.classList.toggle("fa-bars", !open);
        icon.classList.toggle("fa-xmark", open);
      }
    }

    function setOpen(entry, shouldOpen, returnFocus) {
      if (isPersistent(entry)) {
        entry.panel.hidden = false;
        entry.panel.classList.remove("is-open");
        updateToggle(entry, false);
        if (openEntry === entry) {
          openEntry = null;
        }
        return;
      }

      if (shouldOpen && openEntry && openEntry !== entry) {
        setOpen(openEntry, false, false);
      }

      entry.panel.hidden = !shouldOpen;
      entry.panel.classList.toggle("is-open", shouldOpen);
      updateToggle(entry, shouldOpen);

      if (shouldOpen) {
        openEntry = entry;
        window.requestAnimationFrame(function () {
          var target = firstFocusable(entry.panel);
          if (target) {
            target.focus();
          }
        });
      } else {
        if (openEntry === entry) {
          openEntry = null;
        }
        if (returnFocus && document.contains(entry.toggle)) {
          entry.toggle.focus();
        }
      }
    }

    toggles.forEach(function (toggle) {
      var panel = document.getElementById(toggle.getAttribute("aria-controls"));
      if (!panel) {
        return;
      }

      var entry = {
        panel: panel,
        responsiveNav: toggle.hasAttribute("data-nav-toggle") || panel.hasAttribute("data-site-navigation"),
        toggle: toggle
      };
      entries.push(entry);
      panel.classList.remove("is-open");
      panel.hidden = !isPersistent(entry);
      updateToggle(entry, false);

      toggle.addEventListener("click", function () {
        setOpen(entry, toggle.getAttribute("aria-expanded") !== "true", true);
      });

      toArray(panel.querySelectorAll("[data-site-close]")).forEach(function (closeButton) {
        closeButton.addEventListener("click", function () {
          setOpen(entry, false, true);
        });
      });

      panel.addEventListener("click", function (event) {
        if (event.target.closest("a[href]") && !isPersistent(entry)) {
          setOpen(entry, false, false);
        }
      });
    });

    document.addEventListener("keydown", function (event) {
      if (event.key === "Escape" && openEntry) {
        event.preventDefault();
        setOpen(openEntry, false, true);
      }
    });

    document.addEventListener("pointerdown", function (event) {
      if (openEntry && !openEntry.panel.contains(event.target) && !openEntry.toggle.contains(event.target)) {
        setOpen(openEntry, false, false);
      }
    });

    if (desktop) {
      var syncResponsiveNavigation = function () {
        entries.filter(function (entry) { return entry.responsiveNav; }).forEach(function (entry) {
          setOpen(entry, false, false);
        });
      };
      if (typeof desktop.addEventListener === "function") {
        desktop.addEventListener("change", syncResponsiveNavigation);
      } else if (typeof desktop.addListener === "function") {
        desktop.addListener(syncResponsiveNavigation);
      }
    }
  }

  function safeLocalUrl(value) {
    try {
      var url = new window.URL(String(value || ""), window.location.href);
      if (url.origin !== window.location.origin || (url.protocol !== "http:" && url.protocol !== "https:")) {
        return null;
      }
      return url.pathname + url.search + url.hash;
    } catch (error) {
      return null;
    }
  }

  function normalizedSearchRecord(record) {
    if (!record || typeof record !== "object") {
      return null;
    }

    var title = toPlainText(record.title);
    var url = safeLocalUrl(record.url || record.link || record.permalink);
    if (!title || !url) {
      return null;
    }

    var omit = normalizeText(record.search_omit || record.searchOmit);
    if (["1", "true", "yes"].indexOf(omit) !== -1) {
      return null;
    }

    var description = toPlainText(record.description || record.excerpt);
    var content = toPlainText(record.content);
    var type = toPlainText(record.type || record.content_type || record.contentType);
    return {
      content: content,
      description: description,
      normalizedContent: normalizeText(content),
      normalizedDescription: normalizeText(description),
      normalizedTitle: normalizeText(title),
      title: title,
      type: type,
      url: url
    };
  }

  function scoreRecord(record, query) {
    var tokens = normalizeText(query).split(" ").filter(Boolean);
    var combined = [record.normalizedTitle, record.normalizedDescription, record.normalizedContent].join(" ");
    if (!tokens.length || !tokens.every(function (token) { return combined.indexOf(token) !== -1; })) {
      return -1;
    }

    var normalizedQuery = tokens.join(" ");
    var score = 0;
    if (record.normalizedTitle === normalizedQuery) {
      score += 120;
    } else if (record.normalizedTitle.indexOf(normalizedQuery) === 0) {
      score += 80;
    }
    tokens.forEach(function (token) {
      if (record.normalizedTitle.indexOf(token) !== -1) { score += 20; }
      if (record.normalizedDescription.indexOf(token) !== -1) { score += 6; }
      if (record.normalizedContent.indexOf(token) !== -1) { score += 1; }
    });
    return score;
  }

  function excerptFor(record, query) {
    var text = record.description || record.content;
    if (!text) {
      return "";
    }

    var normalized = normalizeText(text);
    var token = normalizeText(query).split(" ").filter(Boolean)[0] || "";
    var found = token ? normalized.indexOf(token) : -1;
    var start = found > 80 ? found - 80 : 0;
    var excerpt = text.slice(start, start + 240).trim();
    if (start > 0) { excerpt = "…" + excerpt; }
    if (start + 240 < text.length) { excerpt += "…"; }
    return excerpt;
  }

  function renderSearchResults(resultsNode, records, query) {
    var fragment = document.createDocumentFragment();
    records.forEach(function (record) {
      var item = document.createElement(resultsNode.matches("ul, ol") ? "li" : "article");
      var card = item;
      if (item.localName === "li") {
        card = document.createElement("article");
        item.appendChild(card);
      }
      card.className = "search-result-card";

      if (record.type) {
        var type = document.createElement("span");
        type.className = "search-result-type";
        type.textContent = record.type;
        card.appendChild(type);
      }

      var heading = document.createElement("h2");
      var link = document.createElement("a");
      link.href = record.url;
      link.textContent = record.title;
      heading.appendChild(link);
      card.appendChild(heading);

      var excerpt = excerptFor(record, query);
      if (excerpt) {
        var paragraph = document.createElement("p");
        paragraph.textContent = excerpt;
        card.appendChild(paragraph);
      }
      fragment.appendChild(item);
    });
    resultsNode.replaceChildren(fragment);
    resultsNode.hidden = records.length === 0;
  }

  function initLocalSearch(root) {
    var form = root.matches("form") ? root : root.querySelector("form");
    if (!form || form.getAttribute("data-search-enhanced") === "true") {
      return;
    }

    var scope = form.closest("[data-local-search], [data-search-root]") || form.parentElement || root;
    var input = form.querySelector("[data-search-input], input[type='search'], input[name='q']");
    var resultsNode = scope.querySelector("[data-search-results]");
    if (!input || !resultsNode) {
      return;
    }
    form.setAttribute("data-search-enhanced", "true");

    var status = scope.querySelector("[data-search-status]");
    if (!status) {
      status = document.createElement("p");
      status.className = "search-status";
      status.setAttribute("aria-live", "polite");
      status.setAttribute("role", "status");
      resultsNode.parentNode.insertBefore(status, resultsNode);
    }

    var indexPath = scope.getAttribute("data-search-index") || form.getAttribute("data-search-index") || document.body.getAttribute("data-search-index");
    var indexUrl;
    try {
      indexUrl = new window.URL(indexPath, window.location.href);
    } catch (error) {
      return;
    }
    if (indexUrl.origin !== window.location.origin) {
      return;
    }

    var records = [];
    var loaded = false;
    var limit = parseInt(scope.getAttribute("data-search-limit"), 10) || 50;
    var timer = null;
    var params = new window.URLSearchParams(window.location.search);
    var resultsLabel = resultsNode.getAttribute("data-results-label") || scope.getAttribute("data-search-count") || "";
    var emptyLabel = resultsNode.getAttribute("data-empty-label") || scope.getAttribute("data-search-empty-message") || "";
    var errorLabel = scope.getAttribute("data-search-error-message") || "";
    var promptLabel = scope.getAttribute("data-search-prompt-message") || "";

    if (!input.value && params.get("q")) {
      input.value = params.get("q");
    }
    resultsNode.setAttribute("aria-busy", "true");

    function setStatus(query, count) {
      if (!query) {
        status.textContent = promptLabel;
      } else if (count === 0) {
        status.textContent = emptyLabel;
      } else if (resultsLabel) {
        status.textContent = resultsLabel + " “" + query + "” (" + count + ")";
      } else {
        status.textContent = String(count);
      }
    }

    function runSearch(updateUrl) {
      var query = input.value.trim();
      if (!loaded) {
        return;
      }

      if (!query) {
        resultsNode.replaceChildren();
        resultsNode.hidden = true;
        setStatus("", 0);
      } else {
        var matches = records.map(function (record) {
          return { record: record, score: scoreRecord(record, query) };
        }).filter(function (entry) {
          return entry.score >= 0;
        }).sort(function (left, right) {
          return right.score - left.score || left.record.title.localeCompare(right.record.title);
        }).slice(0, limit).map(function (entry) {
          return entry.record;
        });
        renderSearchResults(resultsNode, matches, query);
        setStatus(query, matches.length);
      }

      if (updateUrl && window.history && typeof window.history.replaceState === "function") {
        var nextUrl = new window.URL(window.location.href);
        if (query) { nextUrl.searchParams.set("q", query); } else { nextUrl.searchParams.delete("q"); }
        window.history.replaceState({}, "", nextUrl.pathname + nextUrl.search + nextUrl.hash);
      }
    }

    window.fetch(indexUrl.href, {
      credentials: "same-origin",
      headers: { "Accept": "application/json" }
    }).then(function (response) {
      if (!response.ok) { throw new Error(String(response.status)); }
      return response.json();
    }).then(function (payload) {
      if (!Array.isArray(payload)) { throw new Error("invalid-index"); }
      records = payload.map(normalizedSearchRecord).filter(Boolean);
      loaded = true;
      resultsNode.setAttribute("aria-busy", "false");
      scope.classList.add("is-ready");
      runSearch(false);
    }).catch(function () {
      resultsNode.setAttribute("aria-busy", "false");
      scope.classList.add("has-error");
      status.textContent = errorLabel;
    });

    form.addEventListener("submit", function (event) {
      if (!loaded) { return; }
      event.preventDefault();
      runSearch(true);
    });

    input.addEventListener("input", function () {
      if (!loaded) { return; }
      window.clearTimeout(timer);
      timer = window.setTimeout(function () { runSearch(false); }, 140);
    });
  }

  function filterField(control) {
    if (control.hasAttribute("data-filter-keyword")) {
      return "search";
    }
    return control.getAttribute("data-filter-field") || control.getAttribute("data-filter-select") || control.name || "search";
  }

  function itemFilterValue(item, field) {
    if (!field || field === "search" || field === "query" || field === "keyword") {
      return item.getAttribute("data-filter-search") || item.textContent;
    }
    return item.getAttribute("data-filter-" + field) || item.getAttribute("data-" + field) || "";
  }

  function activeControlValue(control) {
    if (control.matches("button, [role='button']")) {
      return control.getAttribute("aria-pressed") === "true" ? (control.getAttribute("data-filter-value") || "") : "";
    }
    return control.value || "";
  }

  function optionValues(item, field) {
    var raw = String(itemFilterValue(item, field) || "").trim();
    if (!raw) { return []; }
    if (field === "role") {
      return raw.split(/\s+/).filter(Boolean);
    }
    if (field === "institution") {
      return raw.split("|").map(function (value) { return value.trim(); }).filter(Boolean);
    }
    return [raw];
  }

  function optionLabel(item, field, value, index) {
    var labelNode = null;
    var metadataLabels = toArray(item.querySelectorAll("[data-filter-option-field]"));
    var metadataLabel = metadataLabels.find(function (candidate) {
      return candidate.getAttribute("data-filter-option-field") === field &&
        candidate.getAttribute("data-filter-option-value") === value;
    });
    if (metadataLabel && metadataLabel.textContent.trim()) {
      return metadataLabel.textContent.trim();
    }
    if (field === "role") {
      labelNode = item.querySelectorAll(".role-badges .mini-badge")[index] || null;
    } else if (field === "specialty") {
      labelNode = item.querySelector(".mini-badge");
    } else if (field === "institution") {
      labelNode = item.querySelector(".protocol-institution");
    }
    if (labelNode && labelNode.textContent.trim()) {
      return labelNode.textContent.trim().replace(/^\(|\)$/g, "");
    }
    return value.replace(/_/g, " ").replace(/\b[a-z]/g, function (letter) { return letter.toUpperCase(); });
  }

  function populateFilterSelect(select, items) {
    var field = filterField(select);
    var choices = {};
    items.forEach(function (item) {
      optionValues(item, field).forEach(function (value, index) {
        var key = normalizeText(value);
        if (key && !choices[key]) {
          choices[key] = { label: optionLabel(item, field, value, index), value: value };
        }
      });
    });

    var existing = toArray(select.options).map(function (option) { return normalizeText(option.value); });
    Object.keys(choices).sort(function (left, right) {
      if (field === "year" && /^\d+$/.test(left) && /^\d+$/.test(right)) {
        return Number(right) - Number(left);
      }
      return choices[left].label.localeCompare(choices[right].label);
    }).forEach(function (key) {
      if (existing.indexOf(key) !== -1) { return; }
      var option = document.createElement("option");
      option.value = choices[key].value;
      option.textContent = choices[key].label;
      select.appendChild(option);
    });
  }

  function initFilters(root) {
    var form = root.matches("form") ? root : (root.querySelector("[data-filter-form]") || root.querySelector("form"));
    var controlRoot = form || root;
    if (controlRoot.getAttribute("data-filter-enhanced") === "true") {
      return;
    }

    var targetId = controlRoot.getAttribute("data-filter-target") || root.getAttribute("data-filter-target");
    var list = targetId ? document.getElementById(targetId) : root.querySelector("[data-filter-list]");
    var itemRoot = list || root;
    var items = toArray(itemRoot.querySelectorAll("[data-filter-item]"));
    var controls = uniqueElements(toArray(controlRoot.querySelectorAll("[data-filter-control], [data-filter-keyword], [data-filter-select]")));
    if (!items.length || !controls.length) {
      return;
    }
    controlRoot.setAttribute("data-filter-enhanced", "true");

    var stateRoot = list ? list.parentElement : root;
    var status = root.querySelector("[data-filter-status]") || (stateRoot && stateRoot.querySelector("[data-filter-status]"));
    var empty = root.querySelector("[data-filter-empty]") || (stateRoot && stateRoot.querySelector("[data-filter-empty]"));
    var reset = root.querySelector("[data-filter-reset]");

    controls.filter(function (control) { return control.matches("select[data-filter-select]"); }).forEach(function (select) {
      populateFilterSelect(select, items);
    });

    function filtersForControls() {
      return controls.map(function (control) {
        return {
          control: control,
          field: filterField(control),
          mode: control.hasAttribute("data-filter-keyword") || control.matches("input[type='search'], input[type='text']") ? "text" : (control.getAttribute("data-filter-mode") || "exact"),
          value: normalizeText(activeControlValue(control))
        };
      }).filter(function (filter) {
        return filter.value && filter.value !== "all" && filter.value !== "*";
      });
    }

    function matchesFilter(item, filter) {
      var candidate = normalizeText(itemFilterValue(item, filter.field));
      if (filter.mode === "text") {
        return filter.value.split(" ").filter(Boolean).every(function (token) {
          return candidate.indexOf(token) !== -1;
        });
      }
      if (candidate === filter.value) {
        return true;
      }
      var separator = filter.field === "role" ? /\s+/ : (filter.field === "institution" ? /\|/ : /[|,;]/);
      return candidate.split(separator).map(function (value) { return value.trim(); }).indexOf(filter.value) !== -1;
    }

    function applyFilters() {
      var filters = filtersForControls();
      var visible = 0;
      items.forEach(function (item) {
        var matches = filters.every(function (filter) { return matchesFilter(item, filter); });
        item.hidden = !matches;
        if (matches) { visible += 1; }
      });

      if (status) {
        status.textContent = String(root.getAttribute("data-filter-count") || "{count}").replace(/\{count\}/g, String(visible));
      }
      if (empty) {
        empty.hidden = visible !== 0;
      }
      controlRoot.dispatchEvent(new window.CustomEvent("filters:updated", { detail: { visible: visible } }));
    }

    controls.forEach(function (control) {
      if (control.matches("button, [role='button']")) {
        control.addEventListener("click", function (event) {
          event.preventDefault();
          var field = filterField(control);
          controls.forEach(function (peer) {
            if (peer !== control && peer.matches("button, [role='button']") && filterField(peer) === field) {
              peer.setAttribute("aria-pressed", "false");
              peer.classList.remove("active");
            }
          });
          var next = control.getAttribute("aria-pressed") !== "true";
          control.setAttribute("aria-pressed", next ? "true" : "false");
          control.classList.toggle("active", next);
          applyFilters();
        });
      } else {
        control.addEventListener(control.matches("input") ? "input" : "change", applyFilters);
      }
    });

    if (form) {
      form.addEventListener("submit", function (event) {
        event.preventDefault();
        applyFilters();
      });
    }

    if (reset) {
      reset.addEventListener("click", function (event) {
        event.preventDefault();
        controls.forEach(function (control) {
          if (control.matches("button, [role='button']")) {
            var isDefault = control.hasAttribute("data-filter-default");
            control.setAttribute("aria-pressed", isDefault ? "true" : "false");
            control.classList.toggle("active", isDefault);
          } else {
            control.selectedIndex = 0;
            if (control.matches("input")) { control.value = ""; }
          }
        });
        applyFilters();
      });
    }

    itemRoot.classList.add("is-filterable");
    applyFilters();
  }

  function initProtocolPathwayFilter(root) {
    if (!root || root.getAttribute("data-pathway-enhanced") === "true") {
      return;
    }
    var tabs = toArray(root.querySelectorAll("[data-pathway-phase]"));
    var rows = toArray(root.querySelectorAll("[data-phase-row]"));
    if (!tabs.length || !rows.length) {
      return;
    }
    root.setAttribute("data-pathway-enhanced", "true");

    tabs.forEach(function (tab) {
      tab.addEventListener("click", function () {
        var selected = tab.getAttribute("data-pathway-phase") || "all";
        tabs.forEach(function (btn) {
          var active = btn === tab;
          btn.classList.toggle("is-active", active);
          btn.setAttribute("aria-pressed", active ? "true" : "false");
        });
        rows.forEach(function (row) {
          var match = selected === "all" || row.getAttribute("data-phase-row") === selected;
          row.hidden = !match;
        });
      });
    });
  }

  function initProtocolCompare(root) {
    if (!root || root.getAttribute("data-compare-enhanced") === "true") {
      return;
    }
    var dataNode = document.getElementById("protocol-compare-data");
    if (!dataNode) {
      return;
    }
    var payload;
    try {
      payload = JSON.parse(dataNode.textContent || "{}");
    } catch (error) {
      return;
    }
    var protocols = Array.isArray(payload.protocols) ? payload.protocols : [];
    var processMeasures = Array.isArray(payload.process_measures) ? payload.process_measures : [];
    var phases = Array.isArray(payload.phases) ? payload.phases : [];
    var i18n = payload.i18n || {};
    if (!protocols.length) {
      return;
    }
    root.setAttribute("data-compare-enhanced", "true");

    var byId = {};
    protocols.forEach(function (protocol) {
      var map = {};
      (protocol.measures || []).forEach(function (item) {
        var key = String(item.pm_id);
        if (!map[key]) { map[key] = []; }
        map[key].push(item);
      });
      protocol._measureMap = map;
      byId[String(protocol.id)] = protocol;
    });

    var specialties = [];
    protocols.forEach(function (protocol) {
      if (protocol.specialty && specialties.indexOf(protocol.specialty) === -1) {
        specialties.push(protocol.specialty);
      }
    });
    specialties.sort(function (a, b) { return a.localeCompare(b); });

    function initialSlots() {
      var params = new window.URLSearchParams(window.location.search);
      var rawParam = params.get("protocols") || params.get("p") || "";
      var requested = rawParam.split(",").map(function (part) { return part.trim(); }).filter(function (id) {
        return id && Object.prototype.hasOwnProperty.call(byId, id);
      });
      var unique = [];
      requested.forEach(function (id) {
        if (unique.indexOf(id) === -1 && unique.length < 3) {
          unique.push(id);
        }
      });

      if (unique.length === 1) {
        var anchor = byId[unique[0]];
        var peers = protocols.filter(function (candidate) {
          return String(candidate.id) !== unique[0] && candidate.specialty === anchor.specialty;
        }).sort(function (a, b) {
          return (b.is_multicenter ? 1 : 0) - (a.is_multicenter ? 1 : 0) || (b.measure_count - a.measure_count);
        });
        peers.slice(0, 2).forEach(function (peer) {
          unique.push(String(peer.id));
        });
      } else if (unique.length === 0) {
        var defaults = ["8", "18", "16"].filter(function (id) {
          return Object.prototype.hasOwnProperty.call(byId, id);
        });
        if (defaults.length >= 2) {
          unique = defaults;
        } else {
          unique = protocols.slice(0, 3).map(function (p) { return String(p.id); });
        }
      }

      return [unique[0] || "", unique[1] || "", unique[2] || ""];
    }

    var state = {
      slots: initialSlots(),
      specialty: "all",
      phase: "all",
      highlightDiffs: true,
      diffOnly: false
    };

    var countNode = root.querySelector("[data-compare-count]");
    var specialtiesNode = root.querySelector("[data-compare-specialties]");
    var slotNodes = toArray(root.querySelectorAll("[data-compare-slot]"));
    var phasesNode = root.querySelector("[data-compare-phases]");
    var legendNode = root.querySelector("[data-compare-legend]");
    var highlightInput = root.querySelector("[data-compare-highlight]");
    var diffOnlyInput = root.querySelector("[data-compare-diff-only]");
    var copyBtn = root.querySelector("[data-compare-copy]");
    var printBtn = root.querySelector("[data-compare-print]");
    var matrixTable = root.querySelector("[data-compare-matrix]");
    var theadNode = root.querySelector("[data-compare-thead]");
    var tbodyNode = root.querySelector("[data-compare-tbody]");
    var emptyNode = root.querySelector("[data-compare-empty]");
    var metaAccordion = root.querySelector("[data-compare-meta-accordion]");
    var metaTbody = root.querySelector("[data-compare-meta-tbody]");

    function activeSlotEntries() {
      var list = [];
      state.slots.forEach(function (id, slotIndex) {
        if (id && byId[id]) {
          list.push({ slotIndex: slotIndex, protocol: byId[id] });
        }
      });
      return list;
    }

    function syncUrl() {
      if (!window.history || typeof window.history.replaceState !== "function") {
        return;
      }
      var ids = state.slots.filter(Boolean);
      var nextUrl = new window.URL(window.location.href);
      if (ids.length) {
        nextUrl.searchParams.set("protocols", ids.join(","));
      } else {
        nextUrl.searchParams.delete("protocols");
      }
      window.history.replaceState({}, "", nextUrl.pathname + nextUrl.search + nextUrl.hash);
    }

    function shortInstitutionLabel(protocol) {
      if (protocol.is_multicenter) {
        return (i18n.multicenter || "Multicenter") + " (" + protocol.institution_count + " sites)";
      }
      if (protocol.institutions && protocol.institutions.length) {
        return protocol.institutions[0].short_name || protocol.institutions[0].name;
      }
      return "";
    }

    function fullInstitutionSummary(protocol) {
      if (protocol.is_multicenter) {
        return (i18n.multicenter || "Multicenter") + " (" + protocol.institution_count + " " + String(i18n.institutions || "institutions").toLowerCase() + ")";
      }
      if (protocol.institutions && protocol.institutions.length) {
        return protocol.institutions[0].name;
      }
      return "";
    }

    function createEl(tag, className, text) {
      var el = document.createElement(tag);
      if (className) { el.className = className; }
      if (text != null) { el.textContent = text; }
      return el;
    }

    function renderSpecialties() {
      var frag = document.createDocumentFragment();
      var allBtn = createEl("button", "compare-pill" + (state.specialty === "all" ? " is-active" : ""), i18n.all_specialties || "All specialties");
      allBtn.type = "button";
      allBtn.setAttribute("aria-pressed", state.specialty === "all" ? "true" : "false");
      allBtn.addEventListener("click", function () {
        state.specialty = "all";
        renderSpecialties();
        renderSlots();
      });
      frag.appendChild(allBtn);

      specialties.forEach(function (spec) {
        var isActive = state.specialty === spec;
        var btn = createEl("button", "compare-pill" + (isActive ? " is-active" : ""), spec);
        btn.type = "button";
        btn.setAttribute("aria-pressed", isActive ? "true" : "false");
        btn.addEventListener("click", function () {
          state.specialty = spec;
          renderSpecialties();
          renderSlots();
        });
        frag.appendChild(btn);
      });
      specialtiesNode.replaceChildren(frag);
    }

    function renderSlots() {
      var activeCount = state.slots.filter(Boolean).length;
      if (countNode) {
        countNode.textContent = "Comparing " + activeCount + " of 3 protocols";
      }

      var filteredProtocols = state.specialty === "all"
        ? protocols
        : protocols.filter(function (p) { return p.specialty === state.specialty; });

      slotNodes.forEach(function (slotEl, idx) {
        var currentId = state.slots[idx];
        var protocol = currentId ? byId[currentId] : null;
        slotEl.classList.toggle("is-empty", !protocol);
        var frag = document.createDocumentFragment();

        var headRow = createEl("div", "compare-slot-head");
        var label = createEl("label", "compare-slot-label", "Protocol " + (idx + 1));
        var selectId = "compare-slot-select-" + (idx + 1);
        label.setAttribute("for", selectId);
        headRow.appendChild(label);

        if (protocol) {
          var clearBtn = createEl("button", "compare-slot-clear");
          clearBtn.type = "button";
          clearBtn.setAttribute("aria-label", "Remove Protocol " + (idx + 1));
          clearBtn.title = "Clear slot";
          var clearIcon = createEl("i", "fa-solid fa-xmark");
          clearIcon.setAttribute("aria-hidden", "true");
          clearBtn.appendChild(clearIcon);
          clearBtn.addEventListener("click", function () {
            state.slots[idx] = "";
            syncUrl();
            renderAll();
          });
          headRow.appendChild(clearBtn);
        }
        frag.appendChild(headRow);

        var select = createEl("select", "compare-slot-select");
        select.id = selectId;
        var blankOpt = document.createElement("option");
        blankOpt.value = "";
        blankOpt.textContent = protocol ? "— Clear slot —" : "+ Add a protocol to compare…";
        select.appendChild(blankOpt);

        var optionPool = filteredProtocols.slice();
        if (protocol && optionPool.indexOf(protocol) === -1) {
          optionPool.unshift(protocol);
        }
        optionPool.slice().sort(function (a, b) {
          return a.specialty.localeCompare(b.specialty) || a.name.localeCompare(b.name);
        }).forEach(function (candidate) {
          var opt = document.createElement("option");
          opt.value = String(candidate.id);
          opt.textContent = candidate.name + " — " + shortInstitutionLabel(candidate);
          if (String(candidate.id) === currentId) {
            opt.selected = true;
          }
          select.appendChild(opt);
        });

        select.addEventListener("change", function () {
          var chosen = select.value;
          if (chosen) {
            var existingIdx = state.slots.indexOf(chosen);
            if (existingIdx !== -1 && existingIdx !== idx) {
              state.slots[existingIdx] = state.slots[idx];
            }
          }
          state.slots[idx] = chosen;
          syncUrl();
          renderAll();
        });
        frag.appendChild(select);

        if (protocol) {
          var metaWrap = createEl("div", "compare-slot-summary");
          var firstInst = protocol.institutions && protocol.institutions[0];
          if (!protocol.is_multicenter && firstInst && firstInst.logo_url) {
            var mark = document.createElement("img");
            mark.src = firstInst.logo_url;
            mark.alt = "";
            mark.width = 20;
            mark.height = 20;
            mark.className = "compare-slot-mark";
            metaWrap.appendChild(mark);
          } else if (protocol.is_multicenter) {
            metaWrap.appendChild(createEl("span", "compare-slot-multi-badge", protocol.institution_count + " sites"));
          }
          var parts = [
            fullInstitutionSummary(protocol),
            protocol.specialty,
            protocol.assignment_label,
            protocol.measure_count + " elements"
          ].filter(Boolean);
          metaWrap.appendChild(createEl("span", "compare-slot-sub", parts.join(" · ")));
          frag.appendChild(metaWrap);
        } else {
          frag.appendChild(createEl("p", "compare-slot-hint", "Choose any protocol above to align its elements side by side."));
        }

        slotEl.replaceChildren(frag);
      });
    }

    function buildRowsForSelected(entries) {
      var phaseBuckets = {};
      var phaseCounts = {};
      var totalCount = 0;
      var sharedAll = 0;
      var sharedTwo = 0;
      var uniqueOne = 0;

      phases.forEach(function (p) {
        phaseBuckets[p.key] = [];
        phaseCounts[p.key] = 0;
      });

      processMeasures.forEach(function (pm) {
        var key = String(pm.id);
        var cells = entries.map(function (entry) {
          return entry.protocol._measureMap[key] || [];
        });
        var presentCount = cells.filter(function (arr) { return arr.length > 0; }).length;
        if (presentCount === 0) {
          return;
        }
        var differs = entries.length > 1 && presentCount < entries.length;
        totalCount += 1;
        if (presentCount === entries.length) {
          sharedAll += 1;
        } else if (entries.length === 3 && presentCount === 2) {
          sharedTwo += 1;
        } else {
          uniqueOne += 1;
        }

        var bucketKey = Object.prototype.hasOwnProperty.call(phaseBuckets, pm.phase) ? pm.phase : "postop";
        phaseCounts[bucketKey] += 1;
        phaseBuckets[bucketKey].push({
          pm: pm,
          cells: cells,
          presentCount: presentCount,
          differs: differs
        });
      });

      return {
        phaseBuckets: phaseBuckets,
        phaseCounts: phaseCounts,
        totalCount: totalCount,
        sharedAll: sharedAll,
        sharedTwo: sharedTwo,
        uniqueOne: uniqueOne
      };
    }

    function renderPhasePillsAndLegend(entries, summary) {
      var frag = document.createDocumentFragment();
      var allBtn = createEl("button", "compare-phase-pill" + (state.phase === "all" ? " is-active" : ""), (i18n.all_phases || "All phases") + " (" + summary.totalCount + ")");
      allBtn.type = "button";
      allBtn.setAttribute("aria-pressed", state.phase === "all" ? "true" : "false");
      allBtn.addEventListener("click", function () {
        state.phase = "all";
        renderMatrixAndMeta();
      });
      frag.appendChild(allBtn);

      phases.forEach(function (phase) {
        var count = summary.phaseCounts[phase.key] || 0;
        if (count === 0) { return; }
        var isActive = state.phase === phase.key;
        var btn = createEl("button", "compare-phase-pill compare-phase-pill--" + phase.key + (isActive ? " is-active" : ""), phase.label + " (" + count + ")");
        btn.type = "button";
        btn.setAttribute("aria-pressed", isActive ? "true" : "false");
        btn.addEventListener("click", function () {
          state.phase = phase.key;
          renderMatrixAndMeta();
        });
        frag.appendChild(btn);
      });
      phasesNode.replaceChildren(frag);

      if (legendNode) {
        if (entries.length === 3) {
          legendNode.textContent = summary.sharedAll + " shared across all 3 · " + summary.sharedTwo + " in 2 protocols · " + summary.uniqueOne + " unique to 1";
        } else if (entries.length === 2) {
          legendNode.textContent = summary.sharedAll + " shared by both · " + summary.uniqueOne + " unique to 1";
        } else if (entries.length === 1) {
          legendNode.textContent = summary.totalCount + " canonical elements — select a 2nd or 3rd protocol above to compare";
        } else {
          legendNode.textContent = "Select up to 3 protocols above to begin comparing";
        }
      }
    }

    function buildInstitutionsCell(protocol) {
      var td = createEl("td", "compare-inst-subcell");
      var insts = protocol.institutions || [];
      if (!insts.length) {
        td.textContent = i18n.not_listed || "Not listed";
        return td;
      }
      if (!protocol.is_multicenter) {
        var inst = insts[0];
        var wrap = createEl("div", "compare-inst-single");
        if (inst.logo_url) {
          var img = document.createElement("img");
          img.src = inst.logo_url;
          img.alt = "";
          img.width = 20;
          img.height = 20;
          img.loading = "lazy";
          wrap.appendChild(img);
        }
        wrap.appendChild(createEl("span", "", inst.name));
        td.appendChild(wrap);
        return td;
      }

      var strip = createEl("div", "compare-inst-marks-strip");
      var maxVisible = 8;
      var visible = insts.slice(0, maxVisible);
      var remaining = insts.slice(maxVisible);
      visible.forEach(function (inst) {
        var badge = createEl("span", "compare-inst-mark-badge");
        badge.title = inst.name;
        if (inst.logo_url) {
          var img = document.createElement("img");
          img.src = inst.logo_url;
          img.alt = inst.short_name || inst.name;
          img.width = 18;
          img.height = 18;
          img.loading = "lazy";
          badge.appendChild(img);
        } else {
          badge.textContent = (inst.short_name || inst.name).slice(0, 4);
        }
        strip.appendChild(badge);
      });
      if (remaining.length > 0) {
        var more = createEl("span", "compare-inst-more-chip", "+" + remaining.length);
        more.title = remaining.map(function (i) { return i.name; }).join(", ");
        strip.appendChild(more);
      }
      td.appendChild(strip);
      return td;
    }

    function renderMatrixAndMeta() {
      var entries = activeSlotEntries();
      var summary = buildRowsForSelected(entries);
      if (state.phase !== "all" && !(summary.phaseCounts[state.phase] > 0)) {
        state.phase = "all";
      }
      renderPhasePillsAndLegend(entries, summary);

      matrixTable.classList.toggle("compare-highlight-diffs", state.highlightDiffs);
      matrixTable.setAttribute("data-col-count", String(entries.length));

      if (entries.length === 0) {
        theadNode.replaceChildren();
        tbodyNode.replaceChildren();
        metaTbody.replaceChildren();
        metaAccordion.hidden = true;
        emptyNode.hidden = false;
        emptyNode.textContent = "Select at least one protocol above to view and compare pathway elements.";
        return;
      }

      metaAccordion.hidden = false;
      emptyNode.hidden = true;

      // Build THEAD (Row 1: Protocol Columns; Row 2: Institutions Subheader)
      var theadFrag = document.createDocumentFragment();
      var headerRow = document.createElement("tr");
      headerRow.className = "compare-head-row";
      var thMeasure = createEl("th", "compare-col-label", i18n.process_measure || "Process measure");
      thMeasure.scope = "col";
      headerRow.appendChild(thMeasure);

      entries.forEach(function (entry) {
        var p = entry.protocol;
        var th = createEl("th", "compare-col-protocol compare-col-protocol--" + (entry.slotIndex + 1));
        th.scope = "col";
        th.appendChild(createEl("span", "compare-col-inst-eyebrow", shortInstitutionLabel(p)));
        var link = createEl("a", "compare-col-title", p.name);
        link.href = p.url;
        th.appendChild(link);
        headerRow.appendChild(th);
      });
      theadFrag.appendChild(headerRow);

      var instRow = document.createElement("tr");
      instRow.className = "compare-inst-subrow";
      var thInst = createEl("th", "compare-inst-sublabel", i18n.institutions || "Institutions");
      thInst.scope = "row";
      instRow.appendChild(thInst);
      entries.forEach(function (entry) {
        instRow.appendChild(buildInstitutionsCell(entry.protocol));
      });
      theadFrag.appendChild(instRow);
      theadNode.replaceChildren(theadFrag);

      // Build TBODY grouped by Phase
      var tbodyFrag = document.createDocumentFragment();
      var renderedRows = 0;

      phases.forEach(function (phase) {
        if (state.phase !== "all" && state.phase !== phase.key) {
          return;
        }
        var rows = (summary.phaseBuckets[phase.key] || []).filter(function (row) {
          return !state.diffOnly || row.differs;
        });
        if (!rows.length) {
          return;
        }

        var groupTr = createEl("tr", "compare-phase-group-row compare-phase-group-row--" + phase.key);
        var groupTh = document.createElement("th");
        groupTh.colSpan = entries.length + 1;
        groupTh.scope = "colgroup";
        var groupWrap = createEl("div", "compare-phase-group-inner");
        groupWrap.appendChild(createEl("span", "compare-phase-group-title", phase.label));
        groupWrap.appendChild(createEl("span", "compare-phase-group-count", String(rows.length)));
        groupTh.appendChild(groupWrap);
        groupTr.appendChild(groupTh);
        tbodyFrag.appendChild(groupTr);

        rows.forEach(function (row) {
          renderedRows += 1;
          var tr = createEl("tr", "compare-measure-row" + (row.differs ? " is-diff" : " is-shared"));
          var th = createEl("th", "compare-measure-cell");
          th.scope = "row";
          var titleLine = createEl("div", "compare-measure-title-line");
          titleLine.appendChild(createEl("strong", "compare-measure-label", row.pm.label));
          if (row.differs) {
            titleLine.appendChild(createEl("span", "compare-diff-pill", i18n.differs || "Differs"));
          }
          th.appendChild(titleLine);
          if (row.pm.description) {
            th.appendChild(createEl("span", "compare-measure-desc", row.pm.description));
          }
          tr.appendChild(th);

          row.cells.forEach(function (items) {
            if (!items.length) {
              var emptyTd = createEl("td", "compare-spec-cell is-absent");
              emptyTd.appendChild(createEl("span", "compare-absent-label", "— " + (i18n.not_included || "Not included")));
              tr.appendChild(emptyTd);
              return;
            }
            var td = createEl("td", "compare-spec-cell is-present");
            items.forEach(function (item, itemIdx) {
              var block = createEl("div", "compare-spec-item" + (itemIdx > 0 ? " compare-spec-item--extra" : ""));
              var check = createEl("span", "compare-check-dot", "✓");
              check.setAttribute("aria-hidden", "true");
              block.appendChild(check);
              block.appendChild(createEl("span", "compare-spec-text", item.logic || row.pm.description || "Included"));
              td.appendChild(block);
            });
            tr.appendChild(td);
          });
          tbodyFrag.appendChild(tr);
        });
      });

      tbodyNode.replaceChildren(tbodyFrag);
      if (renderedRows === 0) {
        emptyNode.hidden = false;
        emptyNode.textContent = state.diffOnly
          ? "All visible process measures are shared across the selected protocols. Turn off “Differences only” to view every element."
          : "No process measures available for the selected filter.";
      }

      // Build Collapsible Metadata & Resources Table (aligned to same columns)
      var metaFrag = document.createDocumentFragment();
      function addMetaRow(labelText, cellBuilder) {
        var tr = document.createElement("tr");
        var th = createEl("th", "compare-meta-label", labelText);
        th.scope = "row";
        tr.appendChild(th);
        entries.forEach(function (entry) {
          var td = createEl("td", "compare-meta-cell");
          cellBuilder(td, entry.protocol);
          tr.appendChild(td);
        });
        metaFrag.appendChild(tr);
      }

      addMetaRow(i18n.assignment_model || "Assignment model", function (td, p) {
        td.appendChild(createEl("span", "pd-pill pd-pill--assignment", p.assignment_label || i18n.not_listed || "Not listed"));
      });

      addMetaRow((i18n.start_date || "Start date") + " / " + (i18n.last_revision_date || "Last revision"), function (td, p) {
        td.textContent = (p.start_date || "—") + " / " + (p.last_revision_date || "—");
      });

      addMetaRow(i18n.included_procedures || "Included procedures", function (td, p) {
        if (p.included_procedures && p.included_procedures.length) {
          var ul = createEl("ul", "compare-meta-list");
          p.included_procedures.forEach(function (proc) {
            ul.appendChild(createEl("li", "", proc));
          });
          td.appendChild(ul);
        } else {
          td.appendChild(createEl("span", "pd-muted", i18n.not_listed || "Not listed"));
        }
      });

      addMetaRow(i18n.contraindications || "Contraindications", function (td, p) {
        td.textContent = p.contraindications || (i18n.not_listed || "Not listed");
      });

      addMetaRow(i18n.protocol_resources || "Resources", function (td, p) {
        if (p.resources && p.resources.length) {
          var ul = createEl("ul", "compare-resource-list");
          p.resources.forEach(function (res) {
            var li = document.createElement("li");
            var icon = createEl("i", (res.icon || "fa-solid fa-file") + " fa-fw resource-inline-icon resource-inline-icon--" + (res.kind || "file"));
            icon.setAttribute("aria-hidden", "true");
            li.appendChild(icon);
            var a = document.createElement("a");
            a.href = res.url;
            a.textContent = res.title;
            if (res.is_external) { a.rel = "external"; }
            li.appendChild(a);
            ul.appendChild(li);
          });
          td.appendChild(ul);
        } else {
          td.appendChild(createEl("span", "pd-muted", i18n.not_listed || "Not listed"));
        }
      });

      addMetaRow("", function (td, p) {
        var btn = createEl("a", "button button-outline button-small compare-view-link");
        btn.href = p.url;
        btn.textContent = (i18n.view_full_protocol || "View full protocol") + " ";
        var arrow = createEl("i", "fa-solid fa-arrow-right");
        arrow.setAttribute("aria-hidden", "true");
        btn.appendChild(arrow);
        td.appendChild(btn);
      });

      metaTbody.replaceChildren(metaFrag);
    }

    function renderAll() {
      renderSpecialties();
      renderSlots();
      renderMatrixAndMeta();
    }

    if (highlightInput) {
      highlightInput.addEventListener("change", function () {
        state.highlightDiffs = !!highlightInput.checked;
        matrixTable.classList.toggle("compare-highlight-diffs", state.highlightDiffs);
      });
    }
    if (diffOnlyInput) {
      diffOnlyInput.addEventListener("change", function () {
        state.diffOnly = !!diffOnlyInput.checked;
        renderMatrixAndMeta();
      });
    }
    if (copyBtn) {
      copyBtn.addEventListener("click", function () {
        syncUrl();
        var original = copyBtn.textContent;
        var finish = function (msg) {
          copyBtn.textContent = msg;
          window.setTimeout(function () { copyBtn.textContent = original; }, 1600);
        };
        if (navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
          navigator.clipboard.writeText(window.location.href).then(function () {
            finish("Link copied!");
          }).catch(function () {
            finish("URL updated");
          });
        } else {
          finish("URL updated");
        }
      });
    }
    if (printBtn) {
      printBtn.addEventListener("click", function () {
        window.print();
      });
    }

    renderAll();
  }

  function initShuffleLists() {
    toArray(document.querySelectorAll("[data-shuffle-list]")).forEach(function (list) {
      if (list.getAttribute("data-shuffle-enhanced") === "true") {
        return;
      }
      var items = toArray(list.children);
      if (items.length < 2) {
        return;
      }
      list.setAttribute("data-shuffle-enhanced", "true");
      for (var i = items.length - 1; i > 0; i -= 1) {
        var j = Math.floor(Math.random() * (i + 1));
        var temp = items[i];
        items[i] = items[j];
        items[j] = temp;
      }
      var fragment = document.createDocumentFragment();
      items.forEach(function (item) {
        fragment.appendChild(item);
      });
      list.appendChild(fragment);
    });
  }

  function initLeadershipTimeline(shell) {
    if (!shell || shell.getAttribute("data-timeline-enhanced") === "true") {
      return;
    }
    var viewport = shell.querySelector("[data-timeline-viewport]");
    if (!viewport) {
      return;
    }
    shell.setAttribute("data-timeline-enhanced", "true");
    var section = shell.closest(".leadership-history-section") || shell.parentElement;
    var controls = section ? section.querySelector("[data-timeline-controls]") : null;
    var prevBtn = controls ? controls.querySelector("[data-timeline-prev]") : null;
    var nextBtn = controls ? controls.querySelector("[data-timeline-next]") : null;

    function columnStep() {
      var col = viewport.querySelector(".timeline-term-column");
      return col ? Math.round(col.getBoundingClientRect().width + 20) : 316;
    }

    function syncState() {
      var maxScroll = Math.max(0, viewport.scrollWidth - viewport.clientWidth);
      var canScroll = maxScroll > 6;
      var atStart = viewport.scrollLeft <= 4;
      var atEnd = viewport.scrollLeft >= maxScroll - 4;

      shell.classList.toggle("is-scrollable", canScroll);
      shell.classList.toggle("has-scroll-left", canScroll && !atStart);
      shell.classList.toggle("has-scroll-right", canScroll && !atEnd);

      if (controls) {
        controls.hidden = !canScroll;
      }
      if (prevBtn) {
        prevBtn.disabled = !canScroll || atStart;
      }
      if (nextBtn) {
        nextBtn.disabled = !canScroll || atEnd;
      }
    }

    if (prevBtn) {
      prevBtn.addEventListener("click", function () {
        viewport.scrollBy({ left: -columnStep(), behavior: "smooth" });
      });
    }
    if (nextBtn) {
      nextBtn.addEventListener("click", function () {
        viewport.scrollBy({ left: columnStep(), behavior: "smooth" });
      });
    }

    viewport.addEventListener("scroll", syncState, { passive: true });
    window.addEventListener("resize", syncState, { passive: true });
    syncState();
  }

  function init() {
    initSitePanels();
    initShuffleLists();
    uniqueElements(toArray(document.querySelectorAll("[data-leadership-timeline]"))).forEach(initLeadershipTimeline);
    uniqueElements(toArray(document.querySelectorAll("[data-local-search], [data-search-root], [data-search-form]"))).forEach(initLocalSearch);
    uniqueElements(toArray(document.querySelectorAll("[data-filter-root], [data-filter-form]"))).forEach(initFilters);
    uniqueElements(toArray(document.querySelectorAll("[data-pathway-filter-root]"))).forEach(initProtocolPathwayFilter);
    uniqueElements(toArray(document.querySelectorAll("[data-protocol-compare]"))).forEach(initProtocolCompare);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init, { once: true });
  } else {
    init();
  }
})();
