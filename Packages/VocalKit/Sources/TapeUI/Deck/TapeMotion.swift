import VocalCore

public struct TapeMotion: Sendable, Equatable {
    public enum Side: Sendable, Equatable {
        case a, b
    }

    public static let speed = 42.0
    public static let thickness = 1.2
    public static let hubRadius = 4.0
    public static let fullRadius = 11.5
    public static let cellWidth = 2.0
    public static let reverseDuration = 0.35
    public static let shutter = 1.0 / 15
    public static let sideCapacity = Double.pi * (fullRadius * fullRadius - hubRadius * hubRadius) / thickness

    static let trackCount = 4
    private static let bandsPerTrack = SignalFrame.bandCount / trackCount

    public private(set) var travel = 0.0
    public private(set) var side = Side.a
    public private(set) var sideTravel = 0.0
    public private(set) var takeRadius = TapeMotion.hubRadius
    public private(set) var supplyRadius = TapeMotion.fullRadius
    public private(set) var takeAngle = 0.0
    public private(set) var supplyAngle = 0.0
    public private(set) var takeSpin = 0.0
    public private(set) var supplySpin = 0.0
    public private(set) var printCells: [PrintCell] = []

    private var reverseRemaining = 0.0
    private var currentCellIndex = -1
    private var currentCellSums = [Double](repeating: 0, count: TapeMotion.trackCount)
    private var currentCellWeight = 0.0
    private var currentCellLevel = 0.0

    public var isReversing: Bool { reverseRemaining > 0 }

    public init() {}

    public mutating func advance(_ frame: SignalFrame, dt: Double) {
        precondition(frame.bands.count == SignalFrame.bandCount, "SignalFrame must carry \(SignalFrame.bandCount) bands")
        reverseRemaining = max(0, reverseRemaining - dt)

        let step = frame.level * Self.speed * dt
        takeAngle += step / takeRadius
        supplyAngle += step / supplyRadius
        travel += step
        sideTravel += step
        if step > 0 { accumulatePrint(frame, step: step) }

        if sideTravel >= Self.sideCapacity {
            side = side == .a ? .b : .a
            sideTravel = 0
            reverseRemaining = Self.reverseDuration
        }
        takeRadius = (Self.hubRadius * Self.hubRadius + sideTravel * Self.thickness / .pi).squareRoot()
        supplyRadius = (Self.fullRadius * Self.fullRadius - sideTravel * Self.thickness / .pi).squareRoot()
        takeSpin = frame.level * Self.speed / takeRadius
        supplySpin = frame.level * Self.speed / supplyRadius
    }

    public var sideStart: Double { travel - sideTravel }

    private mutating func accumulatePrint(_ frame: SignalFrame, step: Double) {
        let index = Int((travel - step / 2) / Self.cellWidth)
        if index != currentCellIndex {
            currentCellIndex = index
            currentCellSums = [Double](repeating: 0, count: Self.trackCount)
            currentCellWeight = 0
            currentCellLevel = 0
            printCells.append(PrintCell(start: Double(index) * Self.cellWidth, level: 0, tracks: currentCellSums))
        }
        for track in 0..<Self.trackCount {
            let bands = frame.bands[track * Self.bandsPerTrack ..< (track + 1) * Self.bandsPerTrack]
            currentCellSums[track] += bands.reduce(0, +) / Double(Self.bandsPerTrack) * step
        }
        currentCellWeight += step
        currentCellLevel += frame.level * step
        printCells[printCells.count - 1] = PrintCell(
            start: Double(index) * Self.cellWidth,
            level: currentCellLevel / currentCellWeight,
            tracks: currentCellSums.map { $0 / currentCellWeight }
        )
    }
}
