{ ... }:
{
  programs.rio = {
    enable = true;

    settings = {
      theme = "noctalia";
      confirm-before-quit = false;
      copy-on-select = false;
      scrollback-history-limit = 20000;
      padding = [ 0 ];

      cursor = {
        shape = "beam";
        blinking = true;
      };

      fonts = {
        size = 16;
        features = [ "ss02" "ss03" "ss05" "ss19" ];
        use-drawable-chars = true;
        symbol-map = [ ];
        disable-warnings-not-found = false;
        additional-dirs = [ ];

        regular = {
          family = "Maple Mono NF";
          style = "default";
        };
        bold = {
          family = "Maple Mono NF";
          style = "default";
        };
        italic = {
          family = "Maple Mono NF";
          style = "default";
        };
        bold-italic = {
          family = "Maple Mono NF";
          style = "default";
        };
      };

      title.content = "{{ TITLE }}";

      window = {
        width = 600;
        height = 400;
        opacity = 0.95;
      };

      panel = {
        padding = [ 5 ];
        row-gap = 10;
        column-gap = 15;
        border-width = 2.0;
        border-radius = 0.0;
      };

      effects = {
        trail-cursor = true;
        trail-cursor-opacity = 0.6;
        trail-cursor-decay = [ 100 400 ];
        trail-cursor-start-threshold = 2;
      };

      navigation.mode = "Plain";

      scroll.multiplier = 3.0;
    };
  };
}
