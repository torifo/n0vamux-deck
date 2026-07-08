import AVFoundation
import Foundation

enum AppConfiguration {
    static func parse(arguments: [String]) -> WallpaperConfiguration {
        var videoURL: URL?
        var scalingMode: WallpaperScalingMode = .fill
        var iterator = arguments.dropFirst().makeIterator()

        while let argument = iterator.next() {
            switch argument {
            case "--fill":
                scalingMode = .fill
            case "--fit":
                scalingMode = .fit
            case "--stretch":
                scalingMode = .stretch
            case "--help", "-h":
                printHelp()
                Foundation.exit(0)
            default:
                if videoURL == nil {
                    videoURL = URL(fileURLWithPath: argument)
                }
            }
        }

        return WallpaperConfiguration(videoURL: videoURL, scalingMode: scalingMode)
    }

    private static func printHelp() {
        print(
            """
            Usage:
              n0vamux [--fill|--fit|--stretch] [video-path]

            Options:
              --fill      Fill each display and crop overflow. This is the default.
              --fit       Preserve the whole video with letterboxing.
              --stretch   Stretch video to each display bounds.
            """
        )
    }
}

