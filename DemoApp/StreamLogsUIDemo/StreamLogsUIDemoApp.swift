//
// Copyright © 2027 Stream.io Inc. Licensed under the Apache License 2.0.
//

import SwiftUI

@main
struct StreamLogsUIDemoApp: App {
    @StateObject private var store = StoreModel()

    init() {
        Log.setUp()
    }

    var body: some Scene {
        WindowGroup {
            StoreView()
                .environmentObject(store)
        }
    }
}
