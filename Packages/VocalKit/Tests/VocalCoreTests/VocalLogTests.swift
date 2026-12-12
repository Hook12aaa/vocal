import Testing
import VocalCore

@Test func subsystemIsTheBundleIdentifierConsoleFiltersOn() {
    #expect(VocalLog.subsystem == "io.github.vocal.Vocal")
}

@Test func eachCategoryKeepsItsConsoleString() {
    #expect(LogCategory.history.rawValue == "history")
    #expect(LogCategory.inputs.rawValue == "inputs")
    #expect(LogCategory.preferences.rawValue == "preferences")
    #expect(LogCategory.takes.rawValue == "takes")
    #expect(LogCategory.model.rawValue == "model")
    #expect(LogCategory.perf.rawValue == "perf")
    #expect(LogCategory.pasteboard.rawValue == "pasteboard")
    #expect(LogCategory.recorder.rawValue == "recorder")
}
