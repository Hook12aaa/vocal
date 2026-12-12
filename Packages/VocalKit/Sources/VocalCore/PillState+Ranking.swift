extension PillState {
    func prevailing(over earlier: PillState?) -> PillState {
        if case .jam = self { return self }
        if let earlier, case .jam = earlier { return earlier }
        return self
    }
}
