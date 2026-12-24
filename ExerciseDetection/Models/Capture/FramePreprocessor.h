#import <Foundation/Foundation.h>

#ifdef __cplusplus
#import <opencv2/core.hpp>
#endif

NS_ASSUME_NONNULL_BEGIN

/// An upright, tightly packed RGBA image that is ready for pose inference.
@interface PreprocessedFrame : NSObject
@property(nonatomic, readonly) NSData *rgbaData;
@property(nonatomic, readonly) NSInteger width;
@property(nonatomic, readonly) NSInteger height;
- (instancetype)init NS_UNAVAILABLE;
@end

/// Prepares camera frames for the pose model with OpenCV.
@interface FramePreprocessor : NSObject
#ifdef __cplusplus
/// Shrinks the frame, lifts the contrast of dark frames, and converts BGRA to RGBA.
/// The input is left unchanged, because it is also what the user sees on screen.
/// Not thread safe: call it from one queue.
- (nullable PreprocessedFrame *)preprocessBGRA:(const cv::Mat &)image;
#endif
@end

NS_ASSUME_NONNULL_END
