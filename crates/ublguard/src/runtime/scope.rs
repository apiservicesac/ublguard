//! The variables visible at each step of a run.

use sxd_xpath::Value;

/// The bindings of one template invocation, with the blocks opened inside it.
#[derive(Default)]
struct Frame<'document> {
    bindings: Vec<(String, Value<'document>)>,
    block_starts: Vec<usize>,
}

/// Global variables plus those of the template being run.
#[derive(Default)]
pub struct Scope<'document> {
    globals: Vec<(String, Value<'document>)>,
    frames: Vec<Frame<'document>>,
}

impl<'document> Scope<'document> {
    /// Binds a top-level variable or parameter.
    pub fn bind_global(&mut self, name: String, value: Value<'document>) {
        self.globals.push((name, value));
    }

    /// Starts a template invocation, which sees only globals and its own bindings.
    pub fn enter_template(&mut self) {
        self.frames.push(Frame::default());
    }

    /// Ends the current template invocation.
    pub fn leave_template(&mut self) {
        self.frames.pop();
    }

    /// Opens a block, whose bindings vanish when it closes.
    pub fn enter_block(&mut self) {
        if let Some(frame) = self.frames.last_mut() {
            frame.block_starts.push(frame.bindings.len());
        }
    }

    /// Closes the innermost block.
    pub fn leave_block(&mut self) {
        if let Some(frame) = self.frames.last_mut() {
            let start = frame.block_starts.pop().unwrap_or_default();
            frame.bindings.truncate(start);
        }
    }

    /// Binds a variable in the current block, or globally outside any template.
    pub fn bind(&mut self, name: String, value: Value<'document>) {
        match self.frames.last_mut() {
            Some(frame) => frame.bindings.push((name, value)),
            None => self.globals.push((name, value)),
        }
    }

    /// Whether a variable of this name is visible.
    #[must_use]
    pub fn is_bound(&self, name: &str) -> bool {
        self.visible().any(|(bound, _)| bound == name)
    }

    /// Every visible binding, later ones shadowing earlier ones of the same name.
    pub fn visible(&self) -> impl Iterator<Item = &(String, Value<'document>)> {
        let local = self
            .frames
            .last()
            .map_or(&[][..], |frame| frame.bindings.as_slice());
        self.globals.iter().chain(local.iter())
    }
}
