"""Research dashboard shell. Data handlers live in frontend.impl.jac."""
import from endpoints {
    list_games,
    game_history,
    ask_question,
    RankedGame,
    Query,
    Answer
}
import from .components.Icon { Icon }
import from .components.Formatting { metric_label, metric_description }
import from react { useRef }
import from "@jac/runtime" { Link }
import from .components.ResearchOverview { ResearchOverview }
import from .components.RankingsTable { RankingsTable }
import from .components.GameDetails { GameDetails }
import from .components.QuestionPanel { QuestionPanel }
import from .components.ResearchNotes { ResearchNotes }
import from .components.Styles { Styles }
import from .components.Team { Team }
import from .components.ThemeToggle { ThemeToggle }

def:pub Dashboard(page: str = "dashboard") -> JsxElement {
    has games: list[RankedGame] = [],
        minimum: str = "0",
        maximum: str = "100",
        search: str = "",
        sort_by: str = "ev_per_dollar",
        ranked_by: str = "ev_per_dollar",
        loading: bool = True,
        error: str = "",
        selected: RankedGame | None = None,
        history: list[RankedGame] = [],
        history_loading: bool = False,
        history_error: str = "",
        question: str = "",
        answer: Answer | None = None,
        asking: bool = False,
        question_error: str = "",
        active_section: str = "rankings";

    request_id = useRef(0);
    show_rankings = page == "dashboard";
    research_title = "Ask the data" if active_section == "ask" else ("Methodology" if active_section == "methodology" else "Game explorer");
    section_title = "Team" if page == "team" else ("Settings" if page == "settings" else research_title);

    async can with entry {
        if show_rankings { await refresh(); }
    }
    can with [selected] entry {
        if selected {
            details: any = document.getElementById("game-details");
            if details {
                details.scrollIntoView({"behavior": "smooth", "block": "start"});
            }
        }
    }

    async def load(query: Query) -> None;
    async def refresh -> None;
    async def apply_filters(e: FormEvent) -> None;
    async def choose_price(price: str) -> None;
    async def reset_filters -> None;
    async def inspect(item: RankedGame) -> None;
    async def ask(e: FormEvent) -> None;
    async def ask_prompt(prompt: str) -> None;

    return
        <div className="app-layout">
            <title>{"betBetter · Michigan scratch-off research" if show_rankings else section_title + " · betBetter"}</title>
            <link rel="icon" type="image/svg+xml" href="/static/assets/favicon.svg"/>
            <Styles/>
            {<ThemeToggle visible={False}/> if page != "settings" else None}
            <a className="skip-link" href="#main-content">Skip to main content</a>
            <aside className="sidebar" aria-label="Main navigation">
                <a
                    className="wordmark"
                    href={"#main-content" if show_rankings else "/"}
                    aria-label="betBetter home"
                >
                    <span className="brand-symbol">
                        <Icon name="chart" size={24}/>
                    </span>
                    <span>
                        bet
                        <span className="brand-emphasis">Better</span>
                        <span className="brand-period">.</span>
                    </span>
                </a>
                <span className="workspace-label">THE RESEARCH DESK</span>
                <nav className="dashboard-nav" aria-label="Research">
                    <a
                        href={"#rankings" if show_rankings else "/#rankings"}
                        className={"nav-link active"
                            if show_rankings and active_section == "rankings"
                            else "nav-link"}
                        aria-current={"location"
                            if show_rankings and active_section == "rankings"
                            else None}
                        onClick={lambda { active_section = "rankings"; }}
                    >
                        <Icon name="grid"/>
                        Game explorer
                        <span className="nav-count">MI</span>
                    </a>
                    <a
                        href={"#ask" if show_rankings else "/#ask"}
                        className={"nav-link active"
                            if show_rankings and active_section == "ask"
                            else "nav-link"}
                        aria-current={"location" if show_rankings and active_section == "ask" else None}
                        onClick={lambda { active_section = "ask"; }}
                    >
                        <Icon name="spark"/>
                        Ask the data
                    </a>
                    <a
                        href={"#methodology" if show_rankings else "/#methodology"}
                        className={"nav-link active"
                            if show_rankings and active_section == "methodology"
                            else "nav-link"}
                        aria-current={"location"
                            if show_rankings and active_section == "methodology"
                            else None}
                        onClick={lambda { active_section = "methodology"; }}
                    >
                        <Icon name="book"/>
                        Methodology
                    </a>
                </nav>
                <div className="sidebar-bottom">
                    <div className="source-note">
                        <span className="source-icon">
                            <Icon name="shield" size={21}/>
                        </span>
                        <strong>Real data. Clear assumptions.</strong>
                        <p>
                            Independent research powered by official Michigan Lottery data.
                        </p>
                        <a
                            href={"#methodology" if show_rankings else "/#methodology"}
                            onClick={lambda { active_section = "methodology"; }}
                        >
                            See how it works
                            <Icon name="arrow" size={15}/>
                        </a>
                    </div>
                    <span className="sidebar-foot">
                        <span className="status-dot"/>
                        Michigan, USA
                    </span>
                    <nav className="utility-nav" aria-label="Project and preferences">
                        <Link to="/team" className={"nav-link active" if page == "team" else "nav-link"}
                            aria-current={"page" if page == "team" else None}>
                            <Icon name="team"/> Team
                        </Link>
                        <Link to="/settings" className={"nav-link active" if page == "settings" else "nav-link"}
                            aria-current={"page" if page == "settings" else None}>
                            <Icon name="settings"/> Settings
                        </Link>
                    </nav>
                </div>
            </aside>
            <div className="app-content">
                <header className="topbar">
                    <div className="breadcrumb">
                        Research desk
                        <span>/</span>
                        <strong>{section_title}</strong>
                    </div>
                    <span className="source-status">
                        <span className="status-dot"/>
                        Official Michigan data
                    </span>
                </header>
                <main id="main-content" className="shell">
                    {<Team/> if page == "team" else (<section className="settings-page" aria-labelledby="settings-heading">
                        <h1 id="settings-heading">Settings</h1>
                        <section className="panel settings-panel" aria-labelledby="appearance-heading">
                            <div>
                                <h2 id="appearance-heading">Appearance</h2>
                                <p className="section-description">Your theme preference is saved in this browser.</p>
                            </div>
                            <ThemeToggle/>
                        </section>
                    </section> if page == "settings" else <>
                    <section className="hero">
                        <div>
                            <span className="eyebrow">
                                <span className="eyebrow-line"/>
                                THE NUMBERS BEHIND THE TICKET
                            </span>
                            <h1>
                                Less guesswork.
                                <br/>
                                <span>More perspective.</span>
                            </h1>
                            <p>
                                Compare Michigan scratch-offs by estimated return and prize odds. See what the numbers mean before drawing conclusions.
                            </p>
                        </div>
                        <div className="hero-card">
                            <span className="hero-card-icon">
                                <Icon name="chart" size={26}/>
                            </span>
                            <div>
                                <span className="hero-card-label">
                                    A CLEARER VIEW OF THE DATA
                                </span>
                                <strong>
                                    Research. Compare.
                                    <br/>
                                    Keep perspective.
                                </strong>
                                <a
                                    href="#methodology"
                                    onClick={lambda { active_section = "methodology"; }}
                                >
                                    Understand the model
                                    <Icon name="arrow" size={17}/>
                                </a>
                            </div>
                            <span className="hero-card-orbit" aria-hidden="true"/>
                        </div>
                    </section>
                    <details className="getting-started">
                        <summary>New here? Start with these three steps</summary>
                        <ol>
                            <li>Choose a ticket price and apply a ranking. Estimated return per $1 is the starting view.</li>
                            <li>Open a game to inspect its prize counts, launch/current odds, and collection history.</li>
                            <li>Use Ask the data for quick rankings and definitions, or Methodology for the model's assumptions.</li>
                        </ol>
                        <a href="#rankings">Explore games</a>{" · "}<a href="#methodology">Read the methodology</a>
                    </details>
                    <ResearchOverview games={games} loading={loading}/>
                    <section
                        id="rankings"
                        className="panel rankings-panel"
                        aria-labelledby="rankings-heading"
                    >
                        <div className="rankings-heading">
                            <div>
                                <span className="section-kicker">
                                    EXPLORE THE CATALOG
                                </span>
                                <h2 id="rankings-heading">Scratch-off explorer.</h2>
                                <p className="section-description" aria-live="polite">
                                    {"Refreshing results… Give it a moment while the data loads."
                                        if loading
                                        else "Compare games. Follow the data. See the whole picture."}
                                </p>
                            </div>
                            <button
                                className="secondary"
                                type="button"
                                disabled={loading or history_loading}
                                onClick={lambda { refresh(); }}
                            >
                                <Icon name="refresh" size={16}/>
                                Refresh results
                            </button>
                        </div>
                        <form className="filters" onSubmit={apply_filters}>
                            <div className="filter-top">
                                <label className="search-field">
                                    <span className="sr-only">Search games</span>
                                    <Icon name="search" size={19}/>
                                    <input
                                        aria-label="Search games"
                                        placeholder="Search by game name or ID…"
                                        value={search}
                                        onChange={lambda (e: ChangeEvent) { search = e.target.value; }}
                                    />
                                </label>
                                <label className="sort-field">
                                    <Icon name="filter" size={16}/>
                                    <span>Rank by</span>
                                    <select
                                        aria-label="Ranking metric"
                                        value={sort_by}
                                        onChange={lambda (e: ChangeEvent) { sort_by = e.target.value; }}
                                    >
                                        <option value="jackpot_boost">
                                            Jackpot chance change vs launch
                                        </option>
                                        <option value="profit_boost">
                                            Profit chance change vs launch
                                        </option>
                                        <option value="any_boost">
                                            Any-prize chance change vs launch
                                        </option>
                                        <option value="ev_per_dollar">
                                            Estimated return per $1
                                        </option>
                                        <option value="non_jackpot_net_ev">
                                            Net return excluding jackpot
                                        </option>
                                        <option value="any_probability">
                                            Chance of any prize
                                        </option>
                                        <option value="profit_probability">
                                            Chance of profit
                                        </option>
                                        <option value="jackpot_probability">
                                            Jackpot odds
                                        </option>
                                        <option value="top_prizes_remaining">
                                            Top-prize retention
                                        </option>
                                        <option value="ev_change">
                                            Return change since launch
                                        </option>
                                        <option value="jackpot_enrichment">
                                            Jackpot retention vs tickets
                                        </option>
                                    </select>
                                </label>
                                <button
                                    className="primary filter-submit"
                                    type="submit"
                                    disabled={loading or history_loading}
                                >
                                    {"Loading…" if loading else "Apply filters"}
                                    <Icon name="arrow" size={16}/>
                                </button>
                            </div>
                            <div className="filter-bottom">
                                <div
                                    className="price-chips"
                                    aria-label="Quick ticket price filters"
                                >
                                    <span>Ticket price</span>
                                    {[
                                        <button
                                            type="button"
                                            key={price}
                                            className={"price-chip selected"
                                                if (
                                                    price == "All"
                                                    and minimum == "0"
                                                    and maximum == "100"
                                                )
                                                    or (
                                                        minimum == price
                                                        and maximum == price
                                                    )
                                                else "price-chip"}
                                            aria-pressed={(
                                                price == "All"
                                                and minimum == "0"
                                                and maximum == "100"
                                            )
                                                or (
                                                    minimum == price
                                                    and maximum == price
                                                )}
                                            disabled={loading or history_loading}
                                            onClick={lambda { choose_price(price); }}
                                        >
                                            {"All prices"
                                                if price == "All"
                                                else "$" + price}
                                        </button>
                                        for price in [
                                            "All",
                                            "1",
                                            "2",
                                            "5",
                                            "10",
                                            "20",
                                            "30",
                                            "50"
                                        ]
                                    ]}
                                </div>
                                <details className="price-range">
                                    <summary>
                                        Custom range
                                        <Icon name="filter" size={14}/>
                                    </summary>
                                    <div className="range-inputs">
                                        <label>
                                            Min ($)
                                            <input
                                                aria-label="Minimum ticket price"
                                                type="number"
                                                min="0"
                                                max="100"
                                                step="1"
                                                value={minimum}
                                                onChange={lambda (e: ChangeEvent) { minimum = e.target.value; }}
                                            />
                                        </label>
                                        <span>–</span>
                                        <label>
                                            Max ($)
                                            <input
                                                aria-label="Maximum ticket price"
                                                type="number"
                                                min="0"
                                                max="100"
                                                step="1"
                                                value={maximum}
                                                onChange={lambda (e: ChangeEvent) { maximum = e.target.value; }}
                                            />
                                        </label>
                                        <button
                                            className="primary small-button"
                                            type="submit"
                                            disabled={loading or history_loading}
                                        >
                                            Apply
                                        </button>
                                    </div>
                                </details>
                            </div>
                            <p className="metric-explanation" aria-live="polite">
                                <strong>{metric_label(sort_by) + ": "}</strong>{metric_description(sort_by)}
                            </p>
                        </form>
                        <div className="results-caption">
                            <span>
                                <span className="status-dot"/>
                                {str(len(games)) + " games"}
                                <span className="caption-separator">·</span>
                                {"Ranked by " + metric_label(ranked_by).lower()}
                            </span>
                            <button
                                type="button"
                                className="text-button"
                                onClick={lambda { reset_filters(); }}
                                disabled={loading or history_loading}
                            >
                                Reset filters
                            </button>
                        </div>
                        {<p className="error rankings-error" role="alert">{error}</p>
                            if error
                            else None}
                        <RankingsTable
                            games={games}
                            loading={loading}
                            busy={history_loading}
                            metric={ranked_by}
                            onInspect={inspect}
                        />
                    </section>
                    <div className="data-note">
                        <Icon name="info" size={17}/>
                        <p>
                            All probabilities and EVs use estimated ticket inventory. Prize retention alone does not establish favorable odds or a profitable game.
                            <a
                                href="#methodology"
                                onClick={lambda { active_section = "methodology"; }}
                            >
                                How we calculate
                                <Icon name="arrow" size={13}/>
                            </a>{" · "}
                            <a href="https://michiganlottery.com/responsible-gaming" target="_blank" rel="noreferrer">Responsible gaming resources</a>
                        </p>
                    </div>
                    {<GameDetails
                        item={selected}
                        history={history}
                        loading={history_loading}
                        error={history_error}
                        onClose={lambda { selected = None; }}
                        onRetry={lambda { if selected { inspect(selected); }}}
                    />
                        if selected is not None
                        else None}
                    <div className="bottom-grid">
                        <QuestionPanel
                            question={question}
                            answer={answer}
                            asking={asking}
                            error={question_error}
                            onQuestion={lambda (value: str) { question = value; }}
                            onAsk={ask}
                            onPrompt={ask_prompt}
                            onInspect={inspect}
                            busy={history_loading}
                        />
                        <ResearchNotes/>
                    </div>
                    </>)}
                    <footer>
                        <a className="footer-brand" href={"#main-content" if show_rankings else "/"}>
                            betBetter
                            <span>.</span>
                        </a>
                        <p>
                            Independent research. Transparent math. No outcome guarantees.
                        </p>
                        <span>
                            Made for a clearer perspective
                            <Icon name="chart" size={15}/>
                        </span>
                    </footer>
                </main>
            </div>
        </div>;
}
