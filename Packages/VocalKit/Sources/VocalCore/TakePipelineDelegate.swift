@MainActor
protocol TakePipelineDelegate: AnyObject {
    func takeQueued(showing reading: PillState)
    func takeLeftQueue()
    func present(_ newState: PillState)
    func settle(_ outcome: PillState)
    func refreshRestingAndSettle(_ conclusion: TakeConclusion)
}
