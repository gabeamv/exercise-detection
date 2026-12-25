# exercise-detection
iOS mobile app to detect exercise movements.

The app shows the live camera. While you do a movement that it knows, it draws a box around you with the movement's name and a confidence score.

It recognizes squats, lunges, push-ups, bicep curls, shoulder presses, jumping jacks, kettlebell swings and pull-ups. It sees your body but not equipment, so a swing without a kettlebell counts too.

## Run it

You need Xcode 27 or later, and an iPhone with iOS 16 or later. The simulator has no camera.

1. Open `ExerciseDetection.xcodeproj` and wait for Xcode to download the packages.
2. Select the `ExerciseDetection` target, open **Signing & Capabilities**, and choose your team.
3. Select your iPhone and press Run.
4. Prop the phone upright and step back until your whole body is in view.

## How it works

| Layer | Folder | Job |
| --- | --- | --- |
| Model | `Models/Capture` | OpenCV captures frames, shrinks them, lifts the contrast of dark ones and converts their colors. |
| Model | `Models/Pose` | MediaPipe Pose Landmarker finds 33 body landmarks. These become joint angles. |
| Model | `Models/Movement` | Rules score the last 2.5 seconds of joint angles against each movement. |
| View | `Views` | Draws the preview, box, label and confidence. |
| Controller | `Controllers` | Passes frames to the model and results to the view. |

MediaPipe Pose finds landmarks but does not name movements, so `MovementClassifier` does that with hand-written rules. The confidence is how well your motion fits those rules, multiplied by how visible your joints are. It is not a measured probability. To use a trained model instead, replace `MovementClassifier.scores(for:)`.

## Dependencies

Xcode gets these through Swift Package Manager:

- [MediaPipe Tasks](https://github.com/google-ai-edge/mediapipe) 1.5.0
- [OpenCV](https://github.com/yeatse/opencv-spm) 5.1.0, a community package of prebuilt OpenCV

`pose_landmarker_lite.task` is Google's [Pose Landmarker](https://ai.google.dev/edge/mediapipe/solutions/vision/pose_landmarker) lite model.
