public enum AudioInputs {
    public static func available() throws -> [AudioInput] {
        try CoreAudioDeviceDirectory().offerableInputs()
    }

    public static func systemDefault() throws -> AudioInput? {
        try CoreAudioDeviceDirectory().systemDefaultInput()
    }
}
