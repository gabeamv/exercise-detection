#import <UIKit/UIKit.h>

@class OpenCVCamera;
@class PreprocessedFrame;

NS_ASSUME_NONNULL_BEGIN

@protocol OpenCVCameraDelegate <NSObject>
/// Called on the capture queue. The frame is shown on screen only after this returns,
/// so an overlay that is queued on the main queue from here lines up with it.
- (void)camera:(OpenCVCamera *)camera didCaptureFrame:(PreprocessedFrame *)frame;
@end

/// Captures upright portrait video with OpenCV and draws it into a preview view.
/// Use it from the main thread.
@interface OpenCVCamera : NSObject

@property(class, nonatomic, readonly) BOOL isAvailable;
/// Width divided by height of the captured video.
@property(class, nonatomic, readonly) CGFloat aspectRatio;

@property(nonatomic, weak, nullable) id<OpenCVCameraDelegate> delegate;

- (instancetype)initWithPreviewView:(UIView *)previewView NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (void)start;
- (void)stop;
- (void)switchCamera NS_SWIFT_NAME(switchCamera());

@end

NS_ASSUME_NONNULL_END
