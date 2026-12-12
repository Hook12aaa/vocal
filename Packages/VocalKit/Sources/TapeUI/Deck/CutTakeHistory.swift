import VocalCore

struct CutTakeHistory {
    private static let cutStoredBeforeItsQueueCountArrives = 1

    private var oldestFirst: [(id: TakeID, take: CutTake)] = []

    mutating func store(_ take: CutTake, as id: TakeID, queued: Int) {
        oldestFirst.append((id: id, take: take))
        keepTakesStillQueued(queued)
    }

    mutating func keepTakesStillQueued(_ queued: Int) {
        let limit = queued + Self.cutStoredBeforeItsQueueCountArrives
        if oldestFirst.count > limit { oldestFirst.removeFirst(oldestFirst.count - limit) }
    }

    @MainActor func take(for id: TakeID?) -> CutTake {
        guard let id, let stored = oldestFirst.last(where: { $0.id == id }) else { return .unrecorded }
        return stored.take
    }
}
