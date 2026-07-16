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

  function init() {
    initSitePanels();
    uniqueElements(toArray(document.querySelectorAll("[data-local-search], [data-search-root], [data-search-form]"))).forEach(initLocalSearch);
    uniqueElements(toArray(document.querySelectorAll("[data-filter-root], [data-filter-form]"))).forEach(initFilters);
  }

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init, { once: true });
  } else {
    init();
  }
})();
