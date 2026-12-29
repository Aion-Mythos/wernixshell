pub fn text() -> &'static str {
    include_str!("../cheat.txt")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn cheat_mentions_every_command() {
        let t = text();
        for c in [
            "install",
            "remove",
            "search",
            "update",
            "rollback",
            "get",
            "cheat",
            "snap",
            "snaps",
            "fallback",
            "letmeripp",
        ] {
            assert!(t.contains(c), "cheat text missing {c}");
        }
    }
}
