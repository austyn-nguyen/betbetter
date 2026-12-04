"""Bounded, deterministic research questions; no external model latency or invented statistics."""
import re;
import from models { Query, GameSnapshot, RankedGame, Answer }
import from analysis { rank_games }

def normalize_question(question: str) -> str {
    return " ".join(question.lower().split());
}

def basic_explanation(ranked: list[RankedGame], sort_by: str) -> str {
    if not ranked {
        return "No matching games were found.";
    }

    labels = {
        "ev_per_dollar": "gross expected return per dollar",
        "profit_probability": "estimated probability of making a profit",
        "jackpot_probability": "estimated jackpot probability",
        "any_probability": "estimated probability of winning any prize",
        "ev_change": "change in estimated expected return"
    };

    label = labels.get(sort_by, sort_by);
    first = ranked[0];
    m = first.metrics;

    message = f"These games are ranked by {label}. ";

    if sort_by == "ev_per_dollar" and m.ev_per_dollar is not None {
        message += (
            f"{first.game.name} ranks first with an estimated "
            f"gross return of ${m.ev_per_dollar:.3f} per dollar spent. "
        );
    } elif sort_by == "profit_probability" and m.profit_probability is not None {
        message += (
            f"{first.game.name} ranks first with an estimated "
            f"profit probability of {m.profit_probability * 100:.2f}%. "
        );
    } elif sort_by == "jackpot_probability" and m.jackpot_probability is not None {
        message += (
            f"{first.game.name} ranks first with an estimated "
            f"jackpot probability of {m.jackpot_probability * 100:.4f}%. "
        );
    } else {
        message += f"{first.game.name} is ranked first among the matching games. ";
    }

    if len(ranked) > 1 {
        second = ranked[1];
        message += f"{second.game.name} ranks second. ";
    }

    message += (
        "These rankings are based on estimated remaining ticket "
        "inventory and do not guarantee winnings or profits."
    );

    return message;
}


def answer_question(question: str, games: list[GameSnapshot]) -> Answer {
    if not question.strip() or len(question) > 500 {
        raise ValueError("Enter a question between 1 and 500 characters.");
    }

    return calculated_answer(question, games);
}

def calculated_answer(question: str, games: list[GameSnapshot]) -> Answer {
    text = normalize_question(question);

    unsupported = Answer(
        message="I support Michigan scratch-off rankings by return, jackpot odds, any-prize chance, or profit chance, plus explanations of these measures. Try a suggested question or use the explorer filters. Other sports, states, and personalized betting advice are outside this tool's scope.",
        games=[],
        mode="Unsupported question"
    );

    if any(word in text for word in [
        "football", "basketball", "blackjack", "poker",
        "parlay", "powerball", "mega millions",
        "should i", "guaranteed",
        "california", "ohio", "new york"
    ]) {
        return unsupported;
    }

    if any(word in text for word in [
        "predict the winning",
        "predict winning",
        "winning numbers",
        "lottery numbers",
        "next winning number",
        "predict the next draw"
    ]) {
        return Answer(
            message="BetBetter cannot predict winning lottery numbers. It analyzes Michigan scratch-off games using estimated probabilities, expected returns, and published prize information. Lottery outcomes cannot be predicted from these rankings.",
            games=[],
            mode="Unsupported question"
        );
    }

    explaining = any(word in text for word in [
        "why", "explain", "what is", "what does",
        "difference", "mean", "profitable"
    ]);

    if explaining {
        if (
            re.search(r"\bev\b", text) or
            any(word in text for word in [
                "return", "expected", "profit",
                "above", "over $1"
            ])
        ) {
            return Answer(
                message="Expected value (EV) is an estimated average across many tickets, not a prediction for your ticket. Gross return of $0.75 per $1 means an average $0.25 loss per dollar; net EV subtracts ticket cost. Net EV excluding jackpot leaves out the largest prize payout. An estimate above $1 can result from uncertain remaining-ticket inventory and delayed prize claims. It is not evidence of dependable profit. See each game's prize pool and methodology for the assumptions.",
                games=[],
                mode="Metric explanation"
            );
        }

        if any(word in text for word in [
            "odds", "chance", "probability", "probabilities",
            "jackpot", "prize", "inventory"
        ]) {
            return Answer(
                message="Any-prize chance includes prizes equal to the ticket cost. Profit chance counts only prizes greater than the cost. Jackpot means the largest cash prize tier. A 100% relative increase doubles the modeled launch chance; a very rare event is still rare. Compare launch and current 1-in-X odds. Remaining prize counts are published, but remaining ticket inventory is estimated from low-tier prize retention. Unclaimed prizes can already be on sold tickets.",
                games=[],
                mode="Metric explanation"
            );
        }

        return unsupported;
    }

    # Check that the question concerns supported scratch-off data.
    has_game_context = any(word in text for word in [
        "scratch", "game", "ticket", "jackpot", "profit",
        "prize", "return", "expected", "odds", "winning", "$"
    ]) or bool(re.search(r"\bev\b", text));

    if not has_game_context {
        return unsupported;
    }

    has_ranking_intent = any(word in text for word in [
        "best", "top", "rank", "highest", "lowest",
        "compare", "comparison", "better",
        "odds", "chance", "probability", "probabilities",
        "expected", "return", "winning", "profit"
    ]) or bool(re.search(r"\bev\b", text));

    if not has_ranking_intent {
        return unsupported;
    }

    query = Query(limit=5);

    prices = re.findall(r"\$(\d+(?:\.\d+)?)", text);

    if len(prices) > 2 {
        return unsupported;
    }

    if len(prices) == 2 {
        query.min_price = float(prices[0]);
        query.max_price = float(prices[1]);
    } elif len(prices) == 1 {
        price = float(prices[0]);

        if any(word in text for word in [
            "under", "below", "less than"
        ]) {
            query.max_price = price - 0.01;
        } elif any(word in text for word in [
            "up to", "at most", "or less", "no more than"
        ]) {
            query.max_price = price;
        } elif any(word in text for word in [
            "over", "above", "more than"
        ]) {
            query.min_price = price + 0.01;
        } elif "at least" in text {
            query.min_price = price;
        } else {
            query.min_price = price;
            query.max_price = price;
        }
    }

    # Validate ticket prices before calculating rankings.
    if (
        query.min_price < 0 or
        query.max_price > 100 or
        query.max_price < query.min_price
    ) {
        return Answer(
            message="Use a ticket price or range from $0 to $100, with the lower price first. For example: Best $10-$20 scratchers.",
            games=[],
            mode="Check price range"
        );
    }

    counts = re.findall(r"(?:top|best)\s+(\d+)\b", text);

    if counts {
        query.limit = max(1, min(int(counts[0]), 20));
    }

    metric_found = False;

    if "ev change" in text or "improved" in text {
        query.sort_by = "ev_change";
        metric_found = True;
    } elif "jackpot" in text {
        query.sort_by = "jackpot_probability";
        metric_found = True;
    } elif "profit" in text {
        query.sort_by = "profit_probability";
        metric_found = True;
    } elif any(word in text for word in [
        "any prize", "any-prize", "winning anything",
        "winning", "win a prize"
    ]) {
        query.sort_by = "any_probability";
        metric_found = True;
    } elif (
        re.search(r"\bev\b", text) or
        any(word in text for word in [
            "expected", "return", "payout percentage"
        ])
    ) {
        query.sort_by = "ev_per_dollar";
        metric_found = True;
    } elif "odds" in text or "chance" in text or "probabilit" in text {
        query.sort_by = "any_probability";
        metric_found = True;
    }

    # A comparison without a metric needs clarification.
    if (
        not metric_found and
        any(word in text for word in [
            "compare", "comparison", "better"
        ])
    ) {
        return Answer(
            message="I can compare Michigan scratch-off games by expected return, jackpot probability, profit probability, or the chance of winning any prize. Please specify which measure you would like to compare.",
            games=[],
            mode="Clarification needed"
        );
    }

    ids = re.findall(r"(?:game\s*#?|#)\s*(\d+)\b", text);

    if ids {
        query.search = ids[0];
    } else {
        for game in games {
            if game.name.lower() in text {
                query.search = game.name;
                break;
            }
        }
    }

    ranked = rank_games(games, query);

    if ranked {
        message = basic_explanation(ranked, query.sort_by);
    } else {
        message = "No matching Michigan scratch-offs were found. Widen the price range or clear the game name/ID in the explorer.";
    }

    return Answer(
        message=message,
        games=ranked,
        mode="Calculated ranking",
        sort_by=query.sort_by
    );
}
