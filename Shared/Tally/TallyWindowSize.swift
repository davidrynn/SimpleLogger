//
//  TallyWindowSize.swift
//  SimplerLogger
//

/// How big a counter window is drawn: the tally drums (`CountWindow`) and the LCD (`LCDWindow`,
/// `LCDStopwatch`) take the same sizes, so a row or the counter screen asks for one size whichever window it
/// shows. Each window sets its own measurements for each size.
enum TallyWindowSize {
    /// List rows. Both windows have the same footprint here, so names line up whichever window a row has.
    case small
    /// The counter screen's header.
    case large
}
