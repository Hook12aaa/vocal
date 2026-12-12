import Foundation
import VocalCore

struct SystemClock: DateProviding {
    func now() -> Date { Date() }
}
