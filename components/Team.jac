"""Public project credits sourced from the original GitHub repository."""
import from .Icon { Icon }

def:pub Team -> JsxElement {
    contributors = [
        ("Eli Helzberg", "elihelzberg", "eli-helzberg-896702290", "EH"),
        ("Austyn Nguyen", "austyn-nguyen", "austyn-an-nguyen", "AN"),
        ("Xiaohan Xie", "xiaohanxie613", "xiaohanxie613", "XX"),
        ("Anshul Mohanty", "1manshul", "anshulmohanty", "AM")
    ];

    return <section className="team-page" aria-labelledby="team-heading">
        <header className="hero">
            <div>
                <h1 id="team-heading">The betBetter team</h1>
                <p>We built betBetter at the University of Michigan to make scratch-off data easier to explore and understand.</p>
            </div>
            <a className="secondary" href="https://github.com/elihelzberg/betbetter">
                Project on GitHub <Icon name="external" size={15}/>
            </a>
        </header>
        <ul className="team-grid" aria-label="Contributors">
            {[
                <li key={handle} className="panel team-card">
                    <span className="team-initials" aria-hidden="true">{initials}</span>
                    <div>
                        <h2>{name}</h2>
                        <div className="team-profile-links">
                            <a href={"https://github.com/" + handle}
                                aria-label={"View profile on GitHub for " + name}>
                                <Icon name="github" size={15}/> View Profile
                            </a>
                            <a href={"https://www.linkedin.com/in/" + linkedin + "/"}
                                aria-label={"LinkedIn profile for " + name}>
                                LinkedIn <Icon name="external" size={13}/>
                            </a>
                        </div>
                    </div>
                </li> for (name, handle, linkedin, initials) in contributors
            ]}
        </ul>
    </section>;
}
