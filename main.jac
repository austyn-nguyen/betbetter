"""Jac entry point: typed server RPC plus the browser dashboard."""
import from endpoints { list_games, game_history, ask_question }
import from mobile_api { mobile_games, mobile_game_history, mobile_ask }
import startup;
import from .frontend { Dashboard }
import from "@jac/runtime" { Router, Routes, Route }

def:pub app -> JsxElement {
    return <Router>
        <Routes>
            <Route path="/team" element={<Dashboard key="team" page="team"/>}/>
            <Route path="/settings" element={<Dashboard key="settings" page="settings"/>}/>
            <Route path="*" element={<Dashboard key="dashboard"/>}/>
        </Routes>
    </Router>;
}
