//! Command line for ublguard.

mod command_line;
mod report_printer;
mod sent_file_name;

use std::process::ExitCode;

use clap::Parser;

use command_line::CommandLine;

fn main() -> ExitCode {
    CommandLine::parse().execute()
}
