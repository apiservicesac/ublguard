//! Running a rule stylesheet over a document.

mod context_factory;
mod expression_evaluator;
mod focus;
mod reporting_hook;
mod result_fragments;
mod runner;
mod scope;
mod template_selector;

pub use runner::Runner;
