#import "FramePreprocessor.h"

#import <opencv2/imgproc.hpp>

#include <algorithm>
#include <vector>

namespace {
/// The pose model works on inputs of about 256 px, so more detail than this only costs time.
constexpr int kMaximumSide = 512;
/// Mean luma (0-255) below which a frame counts as dark.
constexpr double kDarkFrameLuma = 80.0;
}  // namespace

@interface PreprocessedFrame ()
- (instancetype)initWithRGBA:(const cv::Mat &)image NS_DESIGNATED_INITIALIZER;
@end

@implementation PreprocessedFrame

- (instancetype)initWithRGBA:(const cv::Mat &)image {
    CV_Assert(image.type() == CV_8UC4 && image.isContinuous());
    self = [super init];
    if (self) {
        _rgbaData = [NSData dataWithBytes:image.data length:image.total() * image.elemSize()];
        _width = image.cols;
        _height = image.rows;
    }
    return self;
}

@end

@implementation FramePreprocessor {
    cv::Ptr<cv::CLAHE> _contrast;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _contrast = cv::createCLAHE(2.0, cv::Size(8, 8));
    }
    return self;
}

- (nullable PreprocessedFrame *)preprocessBGRA:(const cv::Mat &)image {
    if (image.empty() || image.type() != CV_8UC4) {
        return nil;
    }

    const double scale = std::min(1.0, double(kMaximumSide) / std::max(image.cols, image.rows));
    cv::Mat resized;
    cv::resize(image, resized, cv::Size(), scale, scale, cv::INTER_AREA);

    cv::Mat bgr;
    cv::cvtColor(resized, bgr, cv::COLOR_BGRA2BGR);
    [self brightenIfDark:bgr];

    cv::Mat rgba;
    cv::cvtColor(bgr, rgba, cv::COLOR_BGR2RGBA);
    return [[PreprocessedFrame alloc] initWithRGBA:rgba];
}

/// Equalizes only the luma channel, so that colors stay the same.
- (void)brightenIfDark:(cv::Mat &)bgr {
    cv::Mat ycrcb;
    cv::cvtColor(bgr, ycrcb, cv::COLOR_BGR2YCrCb);
    if (cv::mean(ycrcb)[0] >= kDarkFrameLuma) {
        return;
    }
    std::vector<cv::Mat> channels;
    cv::split(ycrcb, channels);
    _contrast->apply(channels[0], channels[0]);
    cv::merge(channels, ycrcb);
    cv::cvtColor(ycrcb, bgr, cv::COLOR_YCrCb2BGR);
}

@end
