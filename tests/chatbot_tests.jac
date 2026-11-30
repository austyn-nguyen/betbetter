"""Feedback regressions: suggested prompts, price boundaries, and explicit unsupported scope."""
import from assistant { answer_question }
import from adapters.michigan { demo_snapshots }
import from models { Query }
import from analysis { rank_games }
import from endpoints { ask_question }
import from unittest.mock { patch }

test "all suggested rankings match the explorer" {
    games = [g for g in demo_snapshots() if g.observed_at == "2026-09-29T12:00:00+00:00"];
    prompts = ["Best $10 scratchers", "Top 5 games by jackpot odds", "Best expected return under $20", "Which games have the best chance of any prize?"];
    queries = [Query(min_price=10.0, max_price=10.0, limit=5), Query(sort_by="jackpot_probability", limit=5), Query(max_price=19.99, limit=5), Query(sort_by="any_probability", limit=5)];
    for (i, prompt) in enumerate(prompts) {
        answer = answer_question(prompt, games);
        expected = rank_games(games, queries[i]);
        assert answer.mode == "Calculated ranking";
        assert answer.sort_by == queries[i].sort_by;
        assert [r.game.game_id for r in answer.games] == [r.game.game_id for r in expected];
    }
}

test "price range qualifiers have distinct boundaries" {
    games = [g for g in demo_snapshots() if g.observed_at == "2026-09-29T12:00:00+00:00"];
    for row in answer_question("Best expected return under $20", games).games { assert row.game.ticket_price < 20; }
    assert any(row.game.ticket_price == 20 for row in answer_question("Best expected return up to $20", games).games);
    for row in answer_question("Best over $10 scratchers", games).games { assert row.game.ticket_price > 10; }
    assert answer_question("Best $20-$10 scratchers", games).mode == "Check price range";
}

test "explanations work without data and unsupported topics are not outages" {
    for prompt in ["Explain gross versus net EV", "Why can estimated return exceed $1?", "Why is 100X EV above $1?", "Explain jackpot odds"] {
        result = answer_question(prompt, []);
        assert result.mode == "Metric explanation";
        assert result.games == [];
    }
    for prompt in ["Best college football bets", "hello", "Explain the difference between these games", "Best Ohio scratchers", "Best pizza"] {
        result = answer_question(prompt, []);
        assert result.mode == "Unsupported question";
        assert "unavailable" not in result.message;
    }
}

test "definitions and unsupported questions survive an unavailable catalog" {
    with patch("endpoints.latest_snapshots", side_effect=RuntimeError("catalog unavailable")) {
        assert ask_question("Explain gross versus net EV").mode == "Metric explanation";
        assert ask_question("Best football bets").mode == "Unsupported question";
        with testraises(RuntimeError) { ask_question("Best $10 scratchers"); }
    }
}

test "profit chances and limits remain explicit" {
    assert answer_question("Best chance of profit", []).sort_by == "profit_probability";
    assert answer_question("Best chance of winning anything", []).sort_by == "any_probability";
    with testraises(ValueError) { answer_question("", []); }
    with testraises(ValueError) { answer_question("x" * 501, []); }
}
