import os

extension Logger {
    public static func vocal(_ category: LogCategory) -> Logger {
        Logger(subsystem: VocalLog.subsystem, category: category.rawValue)
    }
}
