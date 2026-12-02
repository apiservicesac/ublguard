//! Removes repetitions applied to lookarounds, which Java accepts and Rust does not.

/// Rewrites `(?!x){2,29}` as `(?!x)`: repeating an assertion that consumes nothing changes nothing.
pub struct LookaroundRepetition;

impl LookaroundRepetition {
    /// The pattern without repeated lookarounds, or `None` when it has none.
    #[must_use]
    pub fn without_repetition(pattern: &str) -> Option<String> {
        let characters: Vec<char> = pattern.chars().collect();
        let mut rewritten = String::with_capacity(pattern.len());
        let mut changed = false;
        let mut index = 0;
        while index < characters.len() {
            if Self::opens_lookaround(&characters, index)
                && let Some(close) = Self::group_end(&characters, index)
            {
                let group: String = characters[index..=close].iter().collect();
                let (minimum, quantifier_length) = Self::quantifier_after(&characters, close + 1);
                if quantifier_length > 0 {
                    changed = true;
                    if minimum > 0 {
                        rewritten.push_str(&group);
                    }
                    index = close + 1 + quantifier_length;
                    continue;
                }
            }
            rewritten.push(characters[index]);
            if characters[index] == '\\' && index + 1 < characters.len() {
                rewritten.push(characters[index + 1]);
                index += 1;
            }
            index += 1;
        }
        changed.then_some(rewritten)
    }

    fn opens_lookaround(characters: &[char], index: usize) -> bool {
        let escaped = index > 0 && characters[index - 1] == '\\';
        !escaped
            && characters.get(index) == Some(&'(')
            && characters.get(index + 1) == Some(&'?')
            && matches!(characters.get(index + 2), Some('=' | '!'))
    }

    fn group_end(characters: &[char], open: usize) -> Option<usize> {
        let mut depth = 0_usize;
        let mut in_class = false;
        let mut index = open;
        while index < characters.len() {
            match characters[index] {
                '\\' => index += 1,
                '[' if !in_class => in_class = true,
                ']' if in_class => in_class = false,
                '(' if !in_class => depth += 1,
                ')' if !in_class => {
                    depth -= 1;
                    if depth == 0 {
                        return Some(index);
                    }
                }
                _ => {}
            }
            index += 1;
        }
        None
    }

    fn quantifier_after(characters: &[char], start: usize) -> (u32, usize) {
        match characters.get(start) {
            Some('+') => (1, 1),
            Some('*' | '?') => (0, 1),
            Some('{') => {
                let Some(length) = characters[start..]
                    .iter()
                    .position(|character| *character == '}')
                else {
                    return (0, 0);
                };
                let inside: String = characters[start + 1..start + length].iter().collect();
                let minimum_text = inside.split(',').next().unwrap_or_default().trim();
                minimum_text
                    .parse::<u32>()
                    .map_or((0, 0), |minimum| (minimum, length + 1))
            }
            _ => (0, 0),
        }
    }
}
