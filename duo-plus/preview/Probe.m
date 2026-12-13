#if TARGET_OS_SIMULATOR && TARGET_OS_IOS
#import "VideoDecoderRenderer.h"

// A calibration surface, not a network stream. Use the production hinge observer,
// video layer and input mapping; draw targets exactly on the measured video rect.
@interface VLDuoSimulatorProbe : UIViewController
@end

@implementation VLDuoSimulatorProbe {
    StreamView *_surface;
    UIView *_renderer, *_pattern;
    VideoDecoderRenderer *_decoder;
    UIViewController *_panel;
    NSString *_settingsCheck;
    UILabel *_readout;
    UILabel *_targets[4];
}

- (BOOL)prefersStatusBarHidden { return YES; }

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;
    _surface = [[StreamView alloc] initWithFrame:self.view.bounds];
    _surface.streamAspectRatio = 2670.0f / 1878.0f;
    [self.view addSubview:_surface];
    _renderer = [[UIView alloc] initWithFrame:_surface.bounds];
    _renderer.userInteractionEnabled = NO;
    [_surface addSubview:_renderer];
    _decoder = [[VideoDecoderRenderer alloc] initWithView:_renderer callbacks:nil streamAspectRatio:_surface.streamAspectRatio];
    _pattern = [UIView new];
    _pattern.backgroundColor = [UIColor colorWithRed:0.055 green:0.18 blue:0.24 alpha:1];
    _pattern.layer.borderColor = [UIColor colorWithRed:0.3 green:0.92 blue:0.78 alpha:1].CGColor;
    _pattern.layer.borderWidth = 1;
    [_renderer addSubview:_pattern];
    for (int i = 0; i < 4; ++i) {
        UILabel *label = [UILabel new];
        label.text = @"×";
        label.textAlignment = NSTextAlignmentCenter;
        label.textColor = UIColor.whiteColor;
        label.backgroundColor = i == 1 ? UIColor.systemRedColor : [UIColor colorWithWhite:1 alpha:0.15];
        label.font = [UIFont systemFontOfSize:21 weight:UIFontWeightMedium];
        [_pattern addSubview:label];
        _targets[i] = label;
    }
    _readout = [UILabel new];
    _readout.font = [UIFont monospacedDigitSystemFontOfSize:14 weight:UIFontWeightMedium];
    _readout.textColor = UIColor.whiteColor;
    _readout.textAlignment = NSTextAlignmentCenter;
    [_pattern addSubview:_readout];

    _panel = [VLDuoSettingsProbe panelForController:self];
    [self addChildViewController:_panel];
    [self.view addSubview:_panel.view];
    [_panel didMoveToParentViewController:self];
    for (NSNotificationName name in @[PublicUtils.hingeStatusDidChangeNotification,
                                      DuoCornerProtection.didChangeNotification]) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(changed:) name:name object:nil];
    }
}

- (void)changed:(NSNotification *)note { [self.view setNeedsLayout]; }

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!self.view.window || !_decoder || CGRectIsEmpty(self.view.bounds)) return;
    _surface.frame = self.view.bounds;
    CGFloat inset = [DuoCornerProtection insetFractionForWindow:self.view.window];
    BOOL changed = [_surface layoutLocalVideoView:_renderer insetFraction:inset];
    if (inset == 0 && !CGRectEqualToRect(_renderer.frame, _surface.bounds)) {
        _renderer.frame = _surface.bounds;
        changed = YES;
    }
    if (changed) [NSNotificationCenter.defaultCenter postNotificationName:@"ScreenChanged" object:self];

    _pattern.frame = _decoder.displayLayer.frame;
    CGRect video = [_renderer convertRect:_pattern.frame toView:_surface];
    CGRect bounds = _surface.bounds;
    CGRect input = _surface.inputGeometry.videoRect;
    CGFloat scale = CGRectGetWidth(_renderer.frame) / CGRectGetWidth(bounds);
    CGFloat w = CGRectGetWidth(video), h = CGRectGetHeight(video);
    CGFloat fit = MIN(CGRectGetWidth(bounds) / 2670, CGRectGetHeight(bounds) / 1878) * scale;
    BOOL aligned = fabs(CGRectGetMidX(video) - CGRectGetMidX(bounds)) < 0.1 &&
        fabs(CGRectGetMidY(video) - CGRectGetMidY(bounds)) < 0.1 &&
        fabs(w - 2670 * fit) < 0.1 && fabs(h - 1878 * fit) < 0.1 &&
        fabs(CGRectGetHeight(_renderer.frame) - CGRectGetHeight(bounds) * scale) < 0.1 &&
        fabs(input.origin.x - video.origin.x) < 0.1 && fabs(input.origin.y - video.origin.y) < 0.1 &&
        fabs(CGRectGetWidth(input) - w) < 0.1 && fabs(CGRectGetHeight(input) - h) < 0.1;
    CGFloat maxError = 0;
    for (int i = 0; i < 4; i++) {
        _targets[i].frame = CGRectMake((i & 1) ? w - 38 : 1, (i & 2) ? h - 28 : 1, 37, 27);
    }
    // Corners, edge midpoints, centre, the four targets and taps beyond the edge.
    for (int i = 0; i < 17; i++) {
        CGPoint point;
        if (i < 9) point = CGPointMake(w * (i % 3) / 2, h * (i / 3) / 2);
        else if (i < 13) point = _targets[i - 9].center;
        else point = CGPointMake((i & 1) ? w + 8 : -8, (i & 2) ? h + 8 : -8);
        CGPoint result = [_surface adjustCoordinatesForVideoArea:[_pattern convertPoint:point toView:_surface]];
        maxError = MAX(maxError, fabs(result.x - MIN(w, MAX(0, point.x))));
        maxError = MAX(maxError, fabs(result.y - MIN(h, MAX(0, point.y))));
    }
    // The client intentionally biases pointer coordinates one point toward the
    // nearest boundary for edge gestures. No additional offset is allowed.
    aligned = aligned && maxError <= 1.01;
    NSInteger pose = PublicUtils.hingeStatus;
    if (pose == 3 && !_settingsCheck) {
        _settingsCheck = @"pending";
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_settingsCheck = [VLDuoSettingsProbe exerciseWithController:self];
            [self.view setNeedsLayout];
        });
    }
    _readout.text = [NSString stringWithFormat:@"模拟串流   ·   2670 × 1878   ·   %.0f%%", scale * 100];
    _readout.frame = CGRectMake(0, h / 2 - 126, w, 28);
    _panel.view.bounds = CGRectMake(0, 0, MIN(336, CGRectGetWidth(bounds) - 36), 172);
    _panel.view.center = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds) + 4);

    NSString *report = [NSString stringWithFormat:
        @"pose=%ld scale=%.2f geometry=%@ settings=%@\nview=%@ video=%@ input=%@ points=17 maxAxisError=%.4fpt\n",
        (long)pose, 100 * scale, aligned ? @"pass" : @"fail", _settingsCheck ?: @"waiting",
        NSStringFromCGRect(bounds), NSStringFromCGRect(video), NSStringFromCGRect(input), maxError];
    [report writeToFile:[NSTemporaryDirectory() stringByAppendingPathComponent:@"duo-report.txt"]
             atomically:YES encoding:NSUTF8StringEncoding error:nil];
}
@end
#endif
