//
//  QueueItem.swift
//  Wavelength
//
//  Created by Touyengkong Yang on 2/22/26.
//

import Foundation

struct QueueItem: Identifiable {
    let id: UUID = UUID()  // unique per queue slot, not per track
    let track: Track
}
