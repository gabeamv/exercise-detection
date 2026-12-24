#import "OpenCVCamera.h"

#import <opencv2/videoio/cap_ios.h>

#import "FramePreprocessor.h"

/// Exposes the moment when OpenCV's capture queue has finished its current frame.
@interface DrainableVideoCamera : CvVideoCamera
- (void)notifyOnMainWhenDrained:(dispatch_block_t)block;
@end

@implementation DrainableVideoCamera

- (void)notifyOnMainWhenDrained:(dispatch_block_t)block {
    dispatch_async(videoDataOutputQueue, ^{
        dispatch_async(dispatch_get_main_queue(), block);
    });
}

@end

@interface OpenCVCamera () <CvVideoCameraDelegate>
@end

@implementation OpenCVCamera {
    DrainableVideoCamera *_camera;
    FramePreprocessor *_preprocessor;
    AVCaptureDevicePosition _position;
    BOOL _shouldRun;
    BOOL _isDraining;
}

+ (BOOL)isAvailable {
    return [UIImagePickerController isSourceTypeAvailable:UIImagePickerControllerSourceTypeCamera];
}

+ (CGFloat)aspectRatio {
    return 720.0 / 1280.0;
}

- (instancetype)initWithPreviewView:(UIView *)previewView {
    self = [super init];
    if (self) {
        _position = AVCaptureDevicePositionFront;
        _preprocessor = [[FramePreprocessor alloc] init];
        _camera = [[DrainableVideoCamera alloc] initWithParentView:previewView];
        _camera.defaultAVCaptureSessionPreset = AVCaptureSessionPreset1280x720;
        _camera.defaultAVCaptureVideoOrientation = AVCaptureVideoOrientationPortrait;
        _camera.defaultFPS = 30;
    }
    return self;
}

- (void)dealloc {
    // OpenCV keeps an unretained pointer to its delegate.
    _camera.delegate = nil;
}

- (void)start {
    _shouldRun = YES;
    [self startIfNeeded];
}

- (void)stop {
    _shouldRun = NO;
    [self restart];
}

- (void)switchCamera {
    _position = _position == AVCaptureDevicePositionFront ? AVCaptureDevicePositionBack
                                                          : AVCaptureDevicePositionFront;
    [self restart];
}

- (void)startIfNeeded {
    if (!_shouldRun || _isDraining || _camera.running || !OpenCVCamera.isAvailable) {
        return;
    }
    _camera.defaultAVCaptureDevicePosition = _position;
    _camera.delegate = self;
    [_camera start];
}

/// Stops the camera, then starts it again if it should still run.
///
/// OpenCV hands each frame to the main thread synchronously. Stopping the session on the main
/// thread during a frame could deadlock, so the capture queue has to finish its frame first.
- (void)restart {
    if (_isDraining || !_camera.running) {
        return;
    }
    _isDraining = YES;
    _camera.delegate = nil;
    [_camera notifyOnMainWhenDrained:^{
        [self->_camera stop];
        self->_isDraining = NO;
        [self startIfNeeded];
    }];
}

#pragma mark - CvVideoCameraDelegate

- (void)processImage:(cv::Mat &)image {
    PreprocessedFrame *frame = [_preprocessor preprocessBGRA:image];
    if (frame) {
        [self.delegate camera:self didCaptureFrame:frame];
    }
}

@end
