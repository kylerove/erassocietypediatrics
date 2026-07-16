(function () {
  "use strict";

  var supportedPages = [
    "home",
    "leadership",
    "contributors",
    "guidelines",
    "meetings",
    "meeting-detail",
    "protocols",
    "protocol-detail",
    "publications"
  ];

  var pageTitles = {
    "home": "Home",
    "leadership": "Leadership",
    "contributors": "Contributors & Champions",
    "guidelines": "Guidelines",
    "meetings": "Meetings",
    "meeting-detail": "Meeting detail",
    "protocols": "Protocols",
    "protocol-detail": "Urology Non-Reconstruction ERAS Protocol (Children's Hospital Colorado)",
    "publications": "Publications"
  };

  var params = new URLSearchParams(window.location.search);
  var requestedPage = params.get("page") || "home";
  var activePage = supportedPages.indexOf(requestedPage) === -1 ? "home" : requestedPage;
  var navPage = activePage === "meeting-detail" ? "meetings" : (activePage === "protocol-detail" ? "protocols" : activePage);

  document.querySelectorAll(".prototype-page").forEach(function (page) {
    page.hidden = page.getAttribute("data-page") !== activePage;
  });

  document.querySelectorAll("[data-nav]").forEach(function (link) {
    var isActive = link.getAttribute("data-nav") === navPage;
    link.classList.toggle("active", isActive);
    if (isActive) {
      link.setAttribute("aria-current", "page");
    } else {
      link.removeAttribute("aria-current");
    }
  });

  document.title = pageTitles[activePage] + " — ERAS® Society Pediatrics prototype";
  document.getElementById("prototype-year").textContent = new Date().getFullYear();

  function scrollToFragment() {
    var fragmentId = window.location.hash.slice(1);
    var fragmentTarget = fragmentId ? document.getElementById(fragmentId) : null;
    if (fragmentTarget) {
      fragmentTarget.scrollIntoView({ block: "start" });
    }
  }

  scrollToFragment();
  window.addEventListener("load", scrollToFragment);
})();
