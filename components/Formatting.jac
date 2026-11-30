"""Display helpers shared by research components. Missing estimates stay explicit."""
import from models { RankedGame }
def:pub money(value: float | None) -> str {
    if value is None {
        return "Not applicable";
    }
    # JavaScript numbers expose locale formatting outside Jac's float type.
    number: any = value;
    return str(
        number.toLocaleString("en-US", {"style": "currency", "currency": "USD"})
    );
}

def:pub percent(value: float | None) -> str {
    return "Not applicable" if value is None else f"{value * 100:.2f}%";
}

def:pub odds(value: float | None) -> str {
    if value is None {
        return "Not applicable";
    }
    if value == 0 {
        return "No prizes left";
    }
    number: any = 1 / value;
    return "1 in " + str(number.toLocaleString("en-US", {"maximumFractionDigits": 0}));
}

def:pub count_label(value: int | None) -> str {
    if value is None {
        return "Not published";
    }
    number: any = value;
    return str(number.toLocaleString("en-US"));
}

def:pub change(value: float | None) -> str {
    if value is None {
        return "Not applicable";
    }
    return ("+" if value > 0 else "") + f"{value * 100:.2f} pp";
}

def:pub boost(value: float | None) -> str {
    if value is None {
        return "No launch profit prizes";
    }
    return ("+" if value > 0 else "") + f"{value * 100:.2f}%";
}

def:pub date_label(value: str) -> str {
    if not value {
        return "Not available";
    }
    return new(Date, value).toLocaleDateString(
        "en-US",
        {"month": "short", "day": "numeric", "year": "numeric", "timeZone": "UTC"}
    );
}

def:pub metric_label(metric: str) -> str {
    labels = {
        "jackpot_boost": "Jackpot chance change",
        "profit_boost": "Profit chance change",
        "any_boost": "Any-prize chance change",
        "ev_per_dollar": "Return per $1",
        "non_jackpot_net_ev": "Net return excl. jackpot",
        "any_probability": "Chance of any prize",
        "profit_probability": "Chance of profit",
        "jackpot_probability": "Jackpot odds",
        "top_prizes_remaining": "Top-prize retention",
        "ev_change": "Return change",
        "jackpot_enrichment": "Jackpot retention vs tickets"
    };
    return labels.get(metric, "Return per $1");
}

def:pub metric_display(item: RankedGame, metric: str) -> str {
    m = item.metrics;
    if metric == "jackpot_boost" {
        return boost(m.jackpot_boost);
    }
    if metric == "profit_boost" {
        return boost(m.profit_boost);
    }
    if metric == "any_boost" {
        return boost(m.any_boost);
    }
    if metric == "non_jackpot_net_ev" {
        return money(m.non_jackpot_net_ev);
    }
    if metric == "any_probability" {
        return percent(m.any_probability);
    }
    if metric == "profit_probability" {
        return percent(m.profit_probability);
    }
    if metric == "jackpot_probability" {
        return odds(m.jackpot_probability);
    }
    if metric == "top_prizes_remaining" {
        return percent(m.top_prizes_remaining);
    }
    if metric == "ev_change" {
        return change(m.ev_change);
    }
    if metric == "jackpot_enrichment" {
        return "Not applicable"
            if m.jackpot_enrichment is None
            else f"{m.jackpot_enrichment:.2f}×";
    }
    return money(m.ev_per_dollar);
}


def:pub metric_description(metric: str) -> str {
    descriptions = {
        "ev_per_dollar": "Estimated average payout for each $1 spent, before subtracting the cost. $0.75 means an average $0.25 loss per dollar. Higher estimates do not guarantee profit.",
        "non_jackpot_net_ev": "Estimated smaller-prize payout per ticket minus the full ticket cost. Jackpot payouts are omitted, but all tickets remain in the calculation.",
        "jackpot_boost": "Relative change in the estimated chance of the largest prize since launch. +100% means twice the launch chance, not a 100% chance of winning. Compare the absolute odds below.",
        "profit_boost": "Relative change in the estimated chance of a prize greater than ticket cost since launch. A positive change does not mean the game is profitable.",
        "any_boost": "Relative change in the estimated chance of any prize since launch, including prizes equal to ticket cost.",
        "any_probability": "Estimated chance of any prize on one ticket, including getting only the ticket cost back.",
        "profit_probability": "Estimated chance of a prize strictly greater than the ticket cost. This is different from average return.",
        "jackpot_probability": "Estimated chance of the largest cash prize. In 1-in-X odds, a smaller X means a higher modeled chance.",
        "top_prizes_remaining": "Unclaimed largest prizes divided by their original count. These published counts do not tell us how many tickets remain for sale.",
        "ev_change": "Change in estimated return per dollar since launch, in percentage points. +5 points means an extra $0.05 of modeled return per $1.",
        "jackpot_enrichment": "Top-prize retention divided by estimated ticket retention. Above 1 means jackpots are retained at a higher rate, not that a ticket is profitable."
    };
    return descriptions.get(metric, "All probabilities and returns rely on estimated remaining ticket inventory.");
}

def:pub timestamp_label(value: str) -> str {
    if not value { return "Not available"; }
    return new(Date, value).toLocaleString("en-US", {"month": "short", "day": "numeric", "year": "numeric", "hour": "numeric", "minute": "2-digit", "timeZone": "UTC"}) + " UTC";
}

def:pub collection_status(value: str) -> str {
    if not value { return "No collection available"; }
    age = (new(Date).getTime() - new(Date, value).getTime()) / 3600000;
    if age < 0 { return "Collection timestamp is ahead of this device's clock"; }
    if age >= 6 { return "Older than 6 hours - showing the last successful collection"; }
    return "Collected within the last 6 hours";
}

def:pub launch_probability(item: RankedGame, category: str) -> float | None {
    g = item.game;
    if g.original_tickets is None or g.original_tickets <= 0 or not g.prizes { return None; }
    top = max([p.amount for p in g.prizes]);
    winners = sum([p.original for p in g.prizes if (category == "any" or (category == "profit" and p.amount > g.ticket_price) or (category == "jackpot" and p.amount == top))]);
    return winners / g.original_tickets;
}

def:pub odds_comparison(item: RankedGame, metric: str) -> str {
    category = "profit" if metric == "profit_boost" else ("any" if metric == "any_boost" else "jackpot");
    current = item.metrics.profit_probability if category == "profit" else (item.metrics.any_probability if category == "any" else item.metrics.jackpot_probability);
    return "Launch: " + odds(launch_probability(item, category)) + " · Current: " + odds(current);
}
