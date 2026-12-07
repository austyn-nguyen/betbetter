"""Browser theme preference shared by the research and team pages."""
import from .Icon { Icon }

def initial_dark_mode -> bool {
    try {
        browser: any = window;
        saved = browser.localStorage.getItem("betbetter-theme");
        if saved == "dark" or saved == "light" { return saved == "dark"; }
    } except Exception {
        # The toggle still works when storage is unavailable.
    }
    preference: any = window.matchMedia("(prefers-color-scheme: dark)");
    return preference.matches == True;
}

def:pub ThemeToggle(visible: bool = True) -> JsxElement {
    has dark_mode: bool = initial_dark_mode();

    can with [dark_mode] entry {
        document.documentElement.setAttribute("data-theme", "dark" if dark_mode else "light");
    }

    if not visible { return <></>; }
    return <button type="button" className="secondary theme-toggle" aria-pressed={dark_mode}
        onClick={lambda {
            next_dark = not dark_mode;
            dark_mode = next_dark;
            try {
                browser: any = window;
                browser.localStorage.setItem("betbetter-theme", "dark" if next_dark else "light");
            } except Exception {
                # The current page keeps the selected theme.
            }
        }}>
        <Icon name={"sun" if dark_mode else "moon"} size={16}/>
        Dark mode
    </button>;
}
