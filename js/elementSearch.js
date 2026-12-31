function elementSearch(type, withDropdown) {
  var filter = $("#elementSearch").val().toLowerCase();
  var testCondition = (elem) =>
    filter === "" || $(elem).text().toLowerCase().indexOf(filter) >= 0;
  $("." + type).each((index, elem) => {
    var elemToChange = null;
    if ($(elem).hasClass("dropdown-item") && withDropdown) {
      elemToChange = $(elem).closest(".dropdown");
    } else elemToChange = elem;
    if (testCondition(elemToChange)) {
      $(elemToChange).show();
      $(elemToChange).children("button").show();
    } else {
      $(elemToChange).hide();
      $(elemToChange).children("button").hide();
    }
  });
}

/* Selecting the text of a book/album button with the mouse must not
   follow the link or toggle the dropdown: swallow the click that ends
   a text selection. */
document.addEventListener(
  "click",
  function (event) {
    var selection = window.getSelection();
    if (!selection || selection.isCollapsed) return;
    var button = event.target.closest && event.target.closest(".btn.text-wrap, .dropdown-item");
    if (button && selection.containsNode(button, true)) {
      event.preventDefault();
      event.stopPropagation();
    }
  },
  true
);
