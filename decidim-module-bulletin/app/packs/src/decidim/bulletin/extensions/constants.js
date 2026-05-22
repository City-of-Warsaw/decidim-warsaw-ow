// Locale configuration
export const LOCALE_DEFAULTS = {
  DEFAULT: "pl",
  SUPPORTED: ["pl", "en"]
};

// Pagination settings
export const PAGINATION = {
  DEFAULT_PAGE: 1,
  PAGE_SIZE: 10
};

// Editor configuration
export const EDITOR_CONFIG = {
  TELEMETRY: false,
  STORAGE_MANAGER: false,
  ASSET_MANAGER: {
    upload: false,
    custom: true
  },
  STYLE: ".txt-red{color: red}"
};

// Newsletter blocks configuration
export const NEWSLETTER_BLOCKS = [
  "sect100", "sect50", "sect30", "sect37", "button", "divider", 
  "text", "text-sect", "image", "quote", "link", "link-block", 
  "grid-items", "list-items"
];

// Additional Polish localization
export const additionalPolishLocales = {
  panels: {
    buttons: {
      titles: {
        undo: "Wstecz",
        redo: "Dalej",
        "set-device-desktop": "Widok desktopowy",
        "set-device-tablet": "Widok tabletu",
        "set-device-mobile": "Widok mobilny",
        "gjs-open-import-template": "Importuj szablon",
        "gjs-toggle-images": "Przełącz obrazy",
        "canvas-clear": "Wyczyść płótno"
      }
    }
  },
  blockManager: {
    labels: {
      "sect100": "Sekcja 100%",
      "sect50": "Sekcja 50%",
      "sect30": "Sekcja 30%",
      "sect37": "Sekcja 3/7",
      "button": "Przycisk",
      "divider": "Separator",
      "text": "Tekst",
      "text-sect": "Sekcja tekstowa",
      "image": "Obraz",
      "quote": "Cytat",
      "link": "Link",
      "link-block": "Blok linku",
      "grid-items": "Elementy siatki",
      "list-items": "Elementy listy"
    }
  },
  domComponents: {
    names: {
      "div": "Blok",
      "textnode": "Tekst",
      "br": "Nowa linia",
      "p": "Akapit"
    }
  },
  styleManager: {
    options: {
      display: {
        block: "Blok",
        inline: "W linii",
        flex: "Flex",
        none: "Ukryty",
        "inline-block": "inline-block"
      },
      float: {
        none: "Żaden",
        left: "Lewo",
        right: "Prawo"
      },
      position: {
        static: "Statyczne",
        relative: "Relatywne",
        absolute: "Absolutne",
        fixed: "Ustalone"
      },
      "flex-direction": {
        "row": "Wiersz",
        "row-reverse": "Wiersz odwrócony",
        "column": "Kolumna",
        "column-reverse": "Kolumna odwrócona"
      },
      "flex-wrap": {
        "nowrap": "Bez zawijania",
        "wrap": "Zawijaj",
        "wrap-reverse": "Zawijaj odwrotnie"
      },
      "justify-content": {
        "flex-start": "Początek",
        "flex-end": "Koniec",
        "center": "Środek",
        "space-between": "Przestrzeń między",
        "space-around": "Przestrzeń wokół",
        "space-evenly": "Równomierna przestrzeń"
      },
      "align-items": {
        "flex-start": "Początek",
        "flex-end": "Koniec",
        "center": "Środek",
        "baseline": "Linia bazowa",
        "stretch": "Rozciągnij"
      },
      "align-content": {
        "flex-start": "Początek",
        "flex-end": "Koniec",
        "center": "Środek",
        "space-between": "Przestrzeń między",
        "space-around": "Przestrzeń wokół",
        "stretch": "Rozciągnij"
      },
      "align-self": {
        "auto": "Auto",
        "flex-start": "Początek",
        "flex-end": "Koniec",
        "center": "Środek",
        "baseline": "Linia bazowa",
        "stretch": "Rozciągnij"
      },
      "font-family": {
        "Arial, Helvetica, sans-serif": "Arial",
        "Arial Black, Gadget, sans-serif": "Arial Black",
        "Brush Script MT, sans-serif": "Brush Script MT",
        "Comic Sans MS, cursive, sans-serif": "Comic Sans MS",
        "Courier New, Courier, monospace": "Courier New",
        "Georgia, serif": "Georgia",
        "Helvetica, sans-serif": "Helvetica",
        "Impact, Charcoal, sans-serif": "Impact",
        "Lucida Sans Unicode, Lucida Grande, sans-serif": "Lucida Sans Unicode",
        "Tahoma, Geneva, sans-serif": "Tahoma",
        "Times New Roman, Times, serif": "Times New Roman",
        "Trebuchet MS, Helvetica, sans-serif": "Trebuchet MS",
        "Verdana, Geneva, sans-serif": "Verdana"
      },
      "font-weight": {
        "100": "Najcieńsza (100)",
        "200": "Bardzo cienka (200)",
        "300": "Cienka (300)",
        "400": "Normalna (400)",
        "500": "Średnia (500)",
        "600": "Półgruba (600)",
        "700": "Gruba (700)",
        "800": "Bardzo gruba (800)",
        "900": "Najgrubsza (900)"
      },
      "text-align": {
        "left": "Do lewej",
        "center": "Do środka",
        "right": "Do prawej",
        "justify": "Wyjustuj"
      },
      "border-style-sub": {
        "none": "Brak",
        "solid": "Ciągła",
        "dotted": "Kropkowana",
        "dashed": "Kreskowana",
        "double": "Podwójna",
        "groove": "Rowkowana",
        "ridge": "Grzbietowa",
        "inset": "Wklęsła",
        "outset": "Wypukła"
      },
      "box-shadow-type": {
        "": "Zewnętrzny",
        "inset": "Wewnętrzny"
      },
      "background-repeat-sub": {
        "repeat": "Powtarzaj",
        "repeat-x": "Powtarzaj poziomo",
        "repeat-y": "Powtarzaj pionowo",
        "no-repeat": "Bez powtarzania"
      },
      "background-position-sub": {
        "left top": "Lewy górny",
        "left center": "Lewy środek",
        "left bottom": "Lewy dolny",
        "right top": "Prawy górny",
        "right center": "Prawy środek",
        "right bottom": "Prawy dolny",
        "center top": "Środek góra",
        "center center": "Środek",
        "center bottom": "Środek dół"
      },
      "background-attachment-sub": {
        "scroll": "Przewijaj",
        "fixed": "Zablokowany",
        "local": "Lokalny"
      },
      "background-size-sub": {
        "auto": "Auto",
        "cover": "Pokryj",
        "contain": "Zmieść"
      },
      "transition-property-sub": {
        "all": "Wszystkie",
        "width": "Szerokość",
        "height": "Wysokość",
        "background-color": "Kolor tła",
        "transform": "Transformacja",
        "box-shadow": "Cień",
        "opacity": "Przezroczystość"
      },
      "transition-timing-function-sub": {
        "linear": "Liniowa",
        "ease": "Łagodna",
        "ease-in": "Łagodne wejście",
        "ease-out": "Łagodne wyjście",
        "ease-in-out": "Łagodne wejście i wyjście"
      },
      "transform-type": {
        "scaleX": "Skaluj X",
        "scaleY": "Skaluj Y",
        "scaleZ": "Skaluj Z",
        "rotateX": "Obróć X",
        "rotateY": "Obróć Y",
        "rotateZ": "Obróć Z",
        "translateX": "Przesuń X",
        "translateY": "Przesuń Y"
      },
      "vertical-align": {
        "baseline": "Linia bazowa",
        "top": "Góra",
        "middle": "Środek",
        "bottom": "Dół"
      },
      "border-collapse": {
        "separate": "Oddzielne",
        "collapse": "Złączone"
      }
    },
    properties: {
      order: "Kolejność",
      opacity: "Przezroczystość",
      "flex-direction": "Kierunek flex",
      "flex-wrap": "Zawijanie flex",
      "justify-content": "Wyrównanie poziome",
      "align-items": "Wyrównanie pionowe",
      "align-content": "Wyrównanie zawartości",
      "flex-basis": "Bazowa wielkość",
      "flex-grow": "Wzrost flex",
      "flex-shrink": "Kurczenie flex",
      "align-self": "Wyrównanie własne",
      "transform-type": "Typ transformacji",
      "transform-value": "Wartość transformacji",
      "text-decoration": "Dekoracja tekstu",
      "font-style": "Styl czcionki",
      "vertical-align": "Wyrównanie pionowe",
      "border-collapse": "Łączenie obramowań"
    }
  },
  assetManager: {
    nextPage: "Następna strona",
    prevPage: "Poprzednia strona"
  }
};
export const additionalEnglishLocales = {
  panels: {
    buttons: {
      titles: {
        "set-device-desktop": "Desktop view",
        "set-device-tablet": "Tablet view",
        "set-device-mobile": "Mobile view",
        "gjs-open-import-template": "Import template",
        "gjs-toggle-images": "Toggle images",
        "undo": "Undo",
        "redo": "Redo",
        "canvas-clear": "Clear canvas"
      }
    }
  },
  styleManager: {
    properties: {
      "display": "Display",
      "float": "Float",
      "position": "Position",
      "top": "Top",
      "right": "Right",
      "left": "Left",
      "bottom": "Bottom",
      "flex-direction": "Flex direction",
      "flex-wrap": "Flex wrap",
      "justify-content": "Justify content",
      "align-items": "Align items",
      "align-content": "Align content",
      "order": "Order",
      "flex-basis": "Flex basis",
      "flex-grow": "Flex grow",
      "flex-shrink": "Flex shrink",
      "align-self": "Align self",
      "width": "Width",
      "height": "Height",
      "max-width": "Max width",
      "min-height": "Min height",
      "margin": "Margin",
      "padding": "Padding",
      "font-family": "Font family",
      "font-size": "Font size",
      "font-weight": "Font weight",
      "letter-spacing": "Letter spacing",
      "color": "Color",
      "line-height": "Line height",
      "text-align": "Text align",
      "text-decoration": "Text decoration",
      "font-style": "Font style",
      "vertical-align": "Vertical align",
      "text-shadow": "Text shadow",
      "background-color": "Background color",
      "border-collapse": "Border collapse",
      "border-radius": "Border radius",
      "border": "Border",
      "box-shadow": "Box shadow",
      "background": "Background",
      "opacity": "Opacity",
      "transition": "Transition",
      "transform": "Transform",
      "transform-type": "Transform type",
      "transform-value": "Transform value"
    },
    options: {
      "display": {
        "block": "Block",
        "inline": "Inline",
        "inline-block": "Inline block",
        "flex": "Flex",
        "none": "None"
      },
      "float": {
        "none": "None",
        "left": "Left",
        "right": "Right"
      },
      "position": {
        "static": "Static",
        "relative": "Relative",
        "absolute": "Absolute",
        "fixed": "Fixed"
      },
      "flex-direction": {
        "row": "Row",
        "row-reverse": "Row reverse",
        "column": "Column",
        "column-reverse": "Column reverse"
      },
      "flex-wrap": {
        "nowrap": "No wrap",
        "wrap": "Wrap",
        "wrap-reverse": "Wrap reverse"
      },
      "justify-content": {
        "flex-start": "Flex start",
        "flex-end": "Flex end",
        "center": "Center",
        "space-between": "Space between",
        "space-around": "Space around",
        "space-evenly": "Space evenly"
      },
      "align-items": {
        "flex-start": "Flex start",
        "flex-end": "Flex end",
        "center": "Center",
        "baseline": "Baseline",
        "stretch": "Stretch"
      },
      "align-content": {
        "flex-start": "Flex start",
        "flex-end": "Flex end",
        "center": "Center",
        "space-between": "Space between",
        "space-around": "Space around",
        "stretch": "Stretch"
      },
      "align-self": {
        "auto": "Auto",
        "flex-start": "Flex start",
        "flex-end": "Flex end",
        "center": "Center",
        "baseline": "Baseline",
        "stretch": "Stretch"
      },
      "border-style-sub": {
        "none": "None",
        "solid": "Solid",
        "dotted": "Dotted",
        "dashed": "Dashed",
        "double": "Double",
        "groove": "Groove",
        "ridge": "Ridge",
        "inset": "Inset",
        "outset": "Outset"
      },
      "box-shadow-type": {
        "": "Outer",
        "inset": "Inner"
      },
      "background-repeat-sub": {
        "repeat": "Repeat",
        "repeat-x": "Repeat horizontally",
        "repeat-y": "Repeat vertically",
        "no-repeat": "No repeat"
      },
      "background-position-sub": {
        "left top": "Left top",
        "left center": "Left center",
        "left bottom": "Left bottom",
        "right top": "Right top",
        "right center": "Right center",
        "right bottom": "Right bottom",
        "center top": "Center top",
        "center center": "Center",
        "center bottom": "Center bottom"
      },
      "background-attachment-sub": {
        "scroll": "Scroll",
        "fixed": "Fixed",
        "local": "Local"
      },
      "background-size-sub": {
        "auto": "Auto",
        "cover": "Cover",
        "contain": "Contain"
      },
      "transition-property-sub": {
        "all": "All",
        "width": "Width",
        "height": "Height",
        "background-color": "Background color",
        "transform": "Transform",
        "box-shadow": "Box shadow",
        "opacity": "Opacity"
      },
      "transition-timing-function-sub": {
        "linear": "Linear",
        "ease": "Ease",
        "ease-in": "Ease in",
        "ease-out": "Ease out",
        "ease-in-out": "Ease in-out"
      },
      "transform-type": {
        "scaleX": "Scale X",
        "scaleY": "Scale Y",
        "scaleZ": "Scale Z",
        "rotateX": "Rotate X",
        "rotateY": "Rotate Y",
        "rotateZ": "Rotate Z",
        "translateX": "Translate X",
        "translateY": "Translate Y"
      },
      "font-family": {
        "Arial, Helvetica, sans-serif": "Arial",
        "Arial Black, Gadget, sans-serif": "Arial Black",
        "Brush Script MT, sans-serif": "Brush Script MT",
        "Comic Sans MS, cursive, sans-serif": "Comic Sans MS",
        "Courier New, Courier, monospace": "Courier New",
        "Georgia, serif": "Georgia",
        "Helvetica, sans-serif": "Helvetica",
        "Impact, Charcoal, sans-serif": "Impact",
        "Lucida Sans Unicode, Lucida Grande, sans-serif": "Lucida Sans Unicode",
        "Tahoma, Geneva, sans-serif": "Tahoma",
        "Times New Roman, Times, serif": "Times New Roman",
        "Trebuchet MS, Helvetica, sans-serif": "Trebuchet MS",
        "Verdana, Geneva, sans-serif": "Verdana"
      },
      "font-weight": {
        "100": "Thin (100)",
        "200": "Extra Light (200)",
        "300": "Light (300)",
        "400": "Normal (400)",
        "500": "Medium (500)",
        "600": "Semi Bold (600)",
        "700": "Bold (700)",
        "800": "Extra Bold (800)",
        "900": "Black (900)"
      },
      "text-align": {
        "left": "Left",
        "center": "Center",
        "right": "Right",
        "justify": "Justify"
      },
      "vertical-align": {
        "baseline": "Baseline",
        "top": "Top",
        "middle": "Middle",
        "bottom": "Bottom"
      },
      "border-collapse": {
        "separate": "Separate",
        "collapse": "Collapse"
      }
    }
  },
  blockManager: {
    labels: {
      "sect100": "1 Section",
      "sect50": "1/2 Section",
      "sect30": "1/3 Section",
      "sect37": "3/7 Section",
      "button": "Button",
      "divider": "Divider",
      "text": "Text",
      "text-sect": "Text Section",
      "image": "Image",
      "quote": "Quote",
      "link": "Link",
      "link-block": "Link Block",
      "grid-items": "Grid Items",
      "list-items": "List Items"
    }
  },
  domComponents: {
    names: {
      "p": "Paragraph",
      "div": "Block",
      "textnode": "Text",
      "br": "Line break"
    }
  },
  traitManager: {
    traits: {
      labels: {
        "alt": "Alt text"
      }
    }
  },
  assetManager: {
    "prevPage": "Previous page",
    "nextPage": "Next page"
  }
};
