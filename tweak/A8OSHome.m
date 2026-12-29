// ======================================================================
//  A8OS  —  Home-screen takeover for the iPad Air 2 (A8 chip)
//  Injected into SpringBoard. Covers Apple's icon grid with our own
//  Liquid Glass home + a first-run Setup. iOS keeps running underneath
//  (lock screen, launching, notifications). Fully reversible: turn the
//  dylib off over SSH and respring.
//  Built by Luigi & Claude.
// ======================================================================
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <objc/message.h>

static NSString *const kSuite = @"com.luigiandclaude.a8os";

static NSUserDefaults *notes(void) {
    static NSUserDefaults *n; static dispatch_once_t o;
    dispatch_once(&o, ^{ n = [[NSUserDefaults alloc] initWithSuiteName:kSuite]; });
    return n;
}

#pragma mark - Our colours

static UIColor *A8Lime(void)   { return [UIColor colorWithRed:0.45 green:0.95 blue:0.35 alpha:1]; }
static UIColor *A8Teal(void)   { return [UIColor colorWithRed:0.30 green:0.85 blue:0.95 alpha:1]; }
static UIColor *A8Orange(void) { return [UIColor colorWithRed:0.95 green:0.55 blue:0.30 alpha:1]; }
static UIColor *A8Purple(void) { return [UIColor colorWithRed:0.65 green:0.45 blue:0.95 alpha:1]; }
static UIColor *A8AvatarColor(NSInteger i) {
    switch (i) { case 1: return A8Lime(); case 2: return A8Teal(); case 3: return A8Purple(); default: return A8Orange(); }
}

#pragma mark - A small app record

@interface A8App : NSObject
@property (nonatomic, copy) NSString *bid;
@property (nonatomic, copy) NSString *name;
@end
@implementation A8App
@end

static UIImage *A8IconFor(NSString *bid) {
    UIImage *img = nil;
    @try {
        SEL sel = @selector(_applicationIconImageForBundleIdentifier:format:scale:);
        if ([UIImage respondsToSelector:sel])
            img = ((UIImage *(*)(id, SEL, NSString *, int, CGFloat))objc_msgSend)([UIImage class], sel, bid, 2, [UIScreen mainScreen].scale);
    } @catch (__unused id e) {}
    return img;
}

static void A8Launch(NSString *bid) {
    if (!bid.length) return;
    @try {
        Class LSAW = NSClassFromString(@"LSApplicationWorkspace");
        id ws = ((id (*)(id, SEL))objc_msgSend)(LSAW, @selector(defaultWorkspace));
        ((BOOL (*)(id, SEL, id))objc_msgSend)(ws, @selector(openApplicationWithBundleID:), bid);
    } @catch (__unused id e) {}
}

static NSArray<A8App *> *A8LoadApps(void) {
    NSMutableArray<A8App *> *out = [NSMutableArray array];
    NSSet *allow = [NSSet setWithArray:@[
        @"com.apple.mobilesafari", @"com.apple.Preferences", @"com.apple.camera",
        @"com.apple.mobileslideshow", @"com.apple.Music", @"com.apple.mobilenotes",
        @"com.apple.mobilecal", @"com.apple.mobiletimer", @"com.apple.weather",
        @"com.apple.calculator", @"com.apple.AppStore", @"com.apple.Maps",
        @"com.apple.Health", @"com.apple.reminders", @"com.apple.mobilemail",
        @"com.apple.MobileSMS", @"com.apple.VoiceMemos", @"com.apple.podcasts",
        @"com.apple.tv", @"com.apple.news", @"com.apple.stocks", @"com.apple.findmy",
        @"com.apple.shortcuts", @"com.apple.files", @"com.apple.Home", @"com.apple.Fitness",
    ]];
    @try {
        Class LSAW = NSClassFromString(@"LSApplicationWorkspace");
        id ws = ((id (*)(id, SEL))objc_msgSend)(LSAW, @selector(defaultWorkspace));
        NSArray *all = ((NSArray *(*)(id, SEL))objc_msgSend)(ws, @selector(allApplications));
        for (id proxy in all) {
            NSString *bid = [proxy performSelector:@selector(applicationIdentifier)];
            NSString *name = [proxy performSelector:@selector(localizedName)];
            NSString *type = @"";
            @try { type = [proxy performSelector:@selector(applicationType)]; } @catch (__unused id e) {}
            if (!bid.length || !name.length) continue;
            if ([bid isEqualToString:@"com.apple.springboard"]) continue;
            BOOL show = [type isEqualToString:@"User"] || [allow containsObject:bid];
            if (!show) continue;
            A8App *a = [A8App new]; a.bid = bid; a.name = name; [out addObject:a];
        }
    } @catch (__unused id e) {}
    [out sortUsingComparator:^NSComparisonResult(A8App *x, A8App *y) { return [x.name caseInsensitiveCompare:y.name]; }];
    return out;
}

#pragma mark - A frosted glass app tile

@interface A8Tile : UICollectionViewCell
@property (nonatomic, strong) UIVisualEffectView *glass;
@property (nonatomic, strong) UIImageView *icon;
@property (nonatomic, strong) UILabel *label;
@end
@implementation A8Tile
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.glass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialLight]];
        self.glass.layer.cornerRadius = 22; self.glass.layer.cornerCurve = kCACornerCurveContinuous;
        self.glass.clipsToBounds = YES; self.glass.layer.borderWidth = 1.0;
        self.glass.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.28].CGColor;
        self.glass.translatesAutoresizingMaskIntoConstraints = NO;
        [self.contentView addSubview:self.glass];

        UIView *gloss = [UIView new]; gloss.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.18];
        gloss.translatesAutoresizingMaskIntoConstraints = NO; [self.glass.contentView addSubview:gloss];

        self.icon = [UIImageView new]; self.icon.contentMode = UIViewContentModeScaleAspectFit;
        self.icon.layer.cornerRadius = 14; self.icon.layer.cornerCurve = kCACornerCurveContinuous; self.icon.clipsToBounds = YES;
        self.icon.translatesAutoresizingMaskIntoConstraints = NO; [self.glass.contentView addSubview:self.icon];

        self.label = [UILabel new]; self.label.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        self.label.textColor = [UIColor whiteColor]; self.label.textAlignment = NSTextAlignmentCenter;
        self.label.adjustsFontSizeToFitWidth = YES; self.label.minimumScaleFactor = 0.7;
        self.label.layer.shadowColor = [UIColor blackColor].CGColor; self.label.layer.shadowOpacity = 0.5;
        self.label.layer.shadowRadius = 2; self.label.layer.shadowOffset = CGSizeMake(0, 1);
        self.label.translatesAutoresizingMaskIntoConstraints = NO; [self.glass.contentView addSubview:self.label];

        [NSLayoutConstraint activateConstraints:@[
            [self.glass.topAnchor constraintEqualToAnchor:self.contentView.topAnchor],
            [self.glass.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
            [self.glass.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],
            [self.glass.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor],
            [gloss.topAnchor constraintEqualToAnchor:self.glass.contentView.topAnchor],
            [gloss.leadingAnchor constraintEqualToAnchor:self.glass.contentView.leadingAnchor],
            [gloss.trailingAnchor constraintEqualToAnchor:self.glass.contentView.trailingAnchor],
            [gloss.heightAnchor constraintEqualToConstant:18],
            [self.icon.centerXAnchor constraintEqualToAnchor:self.glass.contentView.centerXAnchor],
            [self.icon.topAnchor constraintEqualToAnchor:self.glass.contentView.topAnchor constant:16],
            [self.icon.widthAnchor constraintEqualToConstant:54],
            [self.icon.heightAnchor constraintEqualToConstant:54],
            [self.label.leadingAnchor constraintEqualToAnchor:self.glass.contentView.leadingAnchor constant:6],
            [self.label.trailingAnchor constraintEqualToAnchor:self.glass.contentView.trailingAnchor constant:-6],
            [self.label.topAnchor constraintEqualToAnchor:self.icon.bottomAnchor constant:8],
        ]];
    }
    return self;
}
- (void)setHighlighted:(BOOL)h {
    [super setHighlighted:h];
    [UIView animateWithDuration:0.18 delay:0 options:UIViewAnimationOptionBeginFromCurrentState|UIViewAnimationOptionAllowUserInteraction animations:^{
        self.transform = h ? CGAffineTransformMakeScale(0.90, 0.90) : CGAffineTransformIdentity;
        self.glass.alpha = h ? 0.7 : 1.0;
    } completion:nil];
}
@end

#pragma mark - Our own Liquid Glass top bar

@interface A8TopBar : UIView
@property (nonatomic, strong) UILabel *time;
@property (nonatomic, strong) UILabel *date;
@property (nonatomic, strong) UILabel *batt;
@property (nonatomic, strong) UIImageView *battIcon;
@end
@implementation A8TopBar
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark]];
        glass.frame = self.bounds; glass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        glass.userInteractionEnabled = NO; [self addSubview:glass];

        self.time = [UILabel new]; self.time.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold]; self.time.textColor = [UIColor whiteColor];
        self.date = [UILabel new]; self.date.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium]; self.date.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.6];
        UIImageView *wifi = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"wifi"]]; wifi.tintColor = [UIColor whiteColor]; wifi.contentMode = UIViewContentModeScaleAspectFit;
        self.battIcon = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"battery.100"]]; self.battIcon.contentMode = UIViewContentModeScaleAspectFit;
        self.batt = [UILabel new]; self.batt.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]; self.batt.textColor = [UIColor whiteColor];
        for (UIView *v in @[self.time, self.date, wifi, self.battIcon, self.batt]) { v.translatesAutoresizingMaskIntoConstraints = NO; [self addSubview:v]; }
        [NSLayoutConstraint activateConstraints:@[
            [self.time.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:24],
            [self.time.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-5],
            [self.date.leadingAnchor constraintEqualToAnchor:self.time.trailingAnchor constant:12],
            [self.date.centerYAnchor constraintEqualToAnchor:self.time.centerYAnchor],
            [self.batt.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-24],
            [self.batt.centerYAnchor constraintEqualToAnchor:self.time.centerYAnchor],
            [self.battIcon.trailingAnchor constraintEqualToAnchor:self.batt.leadingAnchor constant:-6],
            [self.battIcon.centerYAnchor constraintEqualToAnchor:self.time.centerYAnchor],
            [self.battIcon.widthAnchor constraintEqualToConstant:26], [self.battIcon.heightAnchor constraintEqualToConstant:15],
            [wifi.trailingAnchor constraintEqualToAnchor:self.battIcon.leadingAnchor constant:-12],
            [wifi.centerYAnchor constraintEqualToAnchor:self.time.centerYAnchor],
            [wifi.widthAnchor constraintEqualToConstant:20], [wifi.heightAnchor constraintEqualToConstant:15],
        ]];
        [UIDevice currentDevice].batteryMonitoringEnabled = YES;
        [self tick];
        [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tick) userInfo:nil repeats:YES];
    }
    return self;
}
- (void)tick {
    static NSDateFormatter *tf, *df;
    if (!tf) { tf = [NSDateFormatter new]; tf.dateFormat = @"h:mm"; df = [NSDateFormatter new]; df.dateFormat = @"EEE, MMM d"; }
    NSDate *n = [NSDate date]; self.time.text = [tf stringFromDate:n]; self.date.text = [df stringFromDate:n];
    float lvl = [UIDevice currentDevice].batteryLevel; int pct = lvl < 0 ? 0 : (int)roundf(lvl * 100);
    self.batt.text = [NSString stringWithFormat:@"%d%%", pct];
    NSString *sym = pct > 90 ? @"battery.100" : pct > 55 ? @"battery.75" : pct > 30 ? @"battery.50" : pct > 10 ? @"battery.25" : @"battery.0";
    self.battIcon.image = [UIImage systemImageNamed:sym];
    BOOL charging = [UIDevice currentDevice].batteryState == UIDeviceBatteryStateCharging || [UIDevice currentDevice].batteryState == UIDeviceBatteryStateFull;
    self.battIcon.tintColor = charging ? A8Lime() : (pct <= 15 ? [UIColor redColor] : [UIColor whiteColor]);
}
@end

#pragma mark - The A8OS overlay (home + setup live here)

@interface A8Overlay : UIView <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout, UITextFieldDelegate>
@property (nonatomic, strong) CAGradientLayer *sky;
@property (nonatomic, strong) NSArray<UIView *> *blobs;
@property (nonatomic, strong) UILabel *clock;
@property (nonatomic, strong) UILabel *hello;
@property (nonatomic, strong) UICollectionView *grid;
@property (nonatomic, strong) NSArray<A8App *> *apps;
// setup
@property (nonatomic, strong) UIView *setup;
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic) NSInteger step;
@property (nonatomic) NSInteger avatar;
@end

@implementation A8Overlay

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor blackColor];
        [self buildSky];
        [self buildHeader];
        [self buildGrid];
        [self buildTopBar];
        self.apps = A8LoadApps();
        [self.grid reloadData];
        [self startClock];
        [self driftBlobs];
        if (![notes() boolForKey:@"setupDone"]) [self showSetup];
        else [self refreshHello];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.sky.frame = self.bounds;
    self.setup.frame = self.bounds;
}

#pragma mark Background

- (void)buildSky {
    self.sky = [CAGradientLayer layer];
    self.sky.frame = self.bounds;
    self.sky.colors = @[ (id)[UIColor colorWithRed:0.03 green:0.07 blue:0.10 alpha:1].CGColor,
                         (id)[UIColor colorWithRed:0.05 green:0.12 blue:0.14 alpha:1].CGColor,
                         (id)[UIColor colorWithRed:0.02 green:0.09 blue:0.16 alpha:1].CGColor ];
    self.sky.startPoint = CGPointMake(0, 0); self.sky.endPoint = CGPointMake(1, 1);
    [self.layer addSublayer:self.sky];

    CABasicAnimation *shift = [CABasicAnimation animationWithKeyPath:@"colors"];
    shift.toValue = @[ (id)[UIColor colorWithRed:0.02 green:0.11 blue:0.09 alpha:1].CGColor,
                       (id)[UIColor colorWithRed:0.06 green:0.14 blue:0.18 alpha:1].CGColor,
                       (id)[UIColor colorWithRed:0.04 green:0.08 blue:0.14 alpha:1].CGColor ];
    shift.duration = 9.0; shift.autoreverses = YES; shift.repeatCount = HUGE_VALF;
    [self.sky addAnimation:shift forKey:@"breathe"];

    NSMutableArray *bs = [NSMutableArray array];
    UIColor *tints[] = { A8Lime(), A8Teal(), A8Orange() };
    for (int i = 0; i < 3; i++) {
        CGFloat d = 260 + i * 40;
        UIView *blob = [[UIView alloc] initWithFrame:CGRectMake(0, 0, d, d)];
        blob.backgroundColor = [tints[i] colorWithAlphaComponent:0.22];
        blob.layer.cornerRadius = d / 2;
        blob.layer.shadowColor = tints[i].CGColor; blob.layer.shadowOpacity = 0.6;
        blob.layer.shadowRadius = 90; blob.layer.shadowOffset = CGSizeZero;
        [self addSubview:blob]; [bs addObject:blob];
    }
    self.blobs = bs;

    UIVisualEffectView *frost = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    frost.frame = self.bounds; frost.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    frost.alpha = 0.55; frost.userInteractionEnabled = NO; [self addSubview:frost];
}

- (void)driftBlobs {
    CGFloat W = self.bounds.size.width, H = self.bounds.size.height; if (W < 1) return;
    int i = 0;
    for (UIView *blob in self.blobs) {
        CGFloat x = (arc4random_uniform(1000) / 1000.0) * W, y = (arc4random_uniform(1000) / 1000.0) * H;
        NSTimeInterval dur = 14 + i * 5;
        [UIView animateWithDuration:dur delay:0 options:UIViewAnimationOptionCurveEaseInOut|UIViewAnimationOptionAllowUserInteraction animations:^{
            blob.center = CGPointMake(x, y);
        } completion:^(BOOL f){ if (f) [self driftBlobs]; }];
        i++;
    }
}

#pragma mark Header

- (void)buildHeader {
    self.clock = [UILabel new];
    self.clock.font = [UIFont systemFontOfSize:62 weight:UIFontWeightThin];
    self.clock.textColor = [UIColor whiteColor]; self.clock.textAlignment = NSTextAlignmentCenter;
    self.clock.translatesAutoresizingMaskIntoConstraints = NO; [self addSubview:self.clock];

    self.hello = [UILabel new];
    self.hello.font = [UIFont systemFontOfSize:17 weight:UIFontWeightMedium];
    self.hello.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85]; self.hello.textAlignment = NSTextAlignmentCenter;
    self.hello.translatesAutoresizingMaskIntoConstraints = NO; [self addSubview:self.hello];

    [NSLayoutConstraint activateConstraints:@[
        [self.clock.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [self.clock.topAnchor constraintEqualToAnchor:self.topAnchor constant:58],
        [self.hello.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [self.hello.topAnchor constraintEqualToAnchor:self.clock.bottomAnchor constant:-2],
    ]];
}

- (void)buildTopBar {
    A8TopBar *bar = [[A8TopBar alloc] initWithFrame:CGRectZero];
    bar.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:bar];
    [NSLayoutConstraint activateConstraints:@[
        [bar.topAnchor constraintEqualToAnchor:self.topAnchor],
        [bar.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [bar.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [bar.heightAnchor constraintEqualToConstant:44],
    ]];
}

- (void)refreshHello {
    NSString *name = [notes() stringForKey:@"name"]; if (!name.length) name = @"friend";
    self.hello.text = [NSString stringWithFormat:@"Welcome, %@", name];
}

- (void)startClock { [self tick]; [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tick) userInfo:nil repeats:YES]; }
- (void)tick {
    static NSDateFormatter *tf;
    if (!tf) { tf = [NSDateFormatter new]; tf.dateFormat = @"h:mm"; }
    self.clock.text = [tf stringFromDate:[NSDate date]];
}

#pragma mark Grid

- (void)buildGrid {
    UICollectionViewFlowLayout *fl = [UICollectionViewFlowLayout new];
    fl.itemSize = CGSizeMake(96, 116); fl.minimumInteritemSpacing = 16; fl.minimumLineSpacing = 18;
    fl.sectionInset = UIEdgeInsetsMake(10, 22, 40, 22);
    self.grid = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:fl];
    self.grid.backgroundColor = [UIColor clearColor]; self.grid.dataSource = self; self.grid.delegate = self;
    self.grid.alwaysBounceVertical = YES; self.grid.showsVerticalScrollIndicator = NO;
    [self.grid registerClass:[A8Tile class] forCellWithReuseIdentifier:@"tile"];
    self.grid.translatesAutoresizingMaskIntoConstraints = NO; [self addSubview:self.grid];
    [NSLayoutConstraint activateConstraints:@[
        [self.grid.topAnchor constraintEqualToAnchor:self.topAnchor constant:168],
        [self.grid.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [self.grid.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [self.grid.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
    ]];
}
- (NSInteger)collectionView:(UICollectionView *)cv numberOfItemsInSection:(NSInteger)s { return self.apps.count; }
- (UICollectionViewCell *)collectionView:(UICollectionView *)cv cellForItemAtIndexPath:(NSIndexPath *)ip {
    A8Tile *cell = [cv dequeueReusableCellWithReuseIdentifier:@"tile" forIndexPath:ip];
    A8App *a = self.apps[ip.item]; cell.label.text = a.name; cell.icon.image = A8IconFor(a.bid);
    return cell;
}
- (void)collectionView:(UICollectionView *)cv didSelectItemAtIndexPath:(NSIndexPath *)ip {
    [cv deselectItemAtIndexPath:ip animated:NO]; A8Launch(self.apps[ip.item].bid);
}

#pragma mark First-run Setup

- (void)showSetup {
    self.step = 0; self.avatar = 0;
    self.setup = [[UIView alloc] initWithFrame:self.bounds];
    self.setup.backgroundColor = [UIColor colorWithWhite:0.02 alpha:1.0];
    [self addSubview:self.setup];
    [self drawStep];
}

- (UIButton *)pill:(NSString *)title {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    b.backgroundColor = A8Lime(); b.layer.cornerRadius = 26; b.layer.cornerCurve = kCACornerCurveContinuous;
    b.contentEdgeInsets = UIEdgeInsetsMake(14, 44, 14, 44);
    [b addTarget:self action:@selector(nextStep) forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)drawStep {
    for (UIView *v in self.setup.subviews) [v removeFromSuperview];
    CGFloat cx = self.setup.bounds.size.width / 2, cy = self.setup.bounds.size.height / 2;

    UILabel *title = [UILabel new]; title.textAlignment = NSTextAlignmentCenter; title.textColor = [UIColor whiteColor];
    UILabel *sub = [UILabel new]; sub.textAlignment = NSTextAlignmentCenter; sub.numberOfLines = 0;
    sub.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.7]; sub.font = [UIFont systemFontOfSize:16 weight:UIFontWeightMedium];

    if (self.step == 0) {
        title.text = @"A8OS"; title.font = [UIFont systemFontOfSize:56 weight:UIFontWeightHeavy];
        sub.text = @"Welcome to your new home.\nLet's set it up.";
    } else if (self.step == 1) {
        title.text = @"What's your name?"; title.font = [UIFont systemFontOfSize:30 weight:UIFontWeightBold];
        sub.text = @"A8OS will greet you with it.";
        self.nameField = [[UITextField alloc] initWithFrame:CGRectMake(cx - 150, cy + 6, 300, 50)];
        self.nameField.textAlignment = NSTextAlignmentCenter; self.nameField.textColor = [UIColor whiteColor];
        self.nameField.font = [UIFont systemFontOfSize:22 weight:UIFontWeightSemibold];
        self.nameField.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"your name" attributes:@{NSForegroundColorAttributeName:[[UIColor whiteColor] colorWithAlphaComponent:0.4]}];
        self.nameField.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.1];
        self.nameField.layer.cornerRadius = 14; self.nameField.autocapitalizationType = UITextAutocapitalizationTypeWords;
        self.nameField.returnKeyType = UIReturnKeyDone; self.nameField.delegate = self;
        NSString *saved = [notes() stringForKey:@"name"]; if (saved.length) self.nameField.text = saved;
        [self.setup addSubview:self.nameField];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self.nameField becomeFirstResponder]; });
    } else if (self.step == 2) {
        title.text = @"Pick your look"; title.font = [UIFont systemFontOfSize:30 weight:UIFontWeightBold];
        sub.text = @"Your A8OS colour.";
        CGFloat total = 4 * 70 + 3 * 20, startX = cx - total / 2 + 35;
        for (NSInteger i = 0; i < 4; i++) {
            UIButton *dot = [UIButton buttonWithType:UIButtonTypeCustom];
            dot.frame = CGRectMake(startX + i * 90 - 35, cy + 10, 70, 70);
            dot.backgroundColor = A8AvatarColor(i); dot.layer.cornerRadius = 35;
            dot.tag = 100 + i;
            dot.layer.borderWidth = (i == self.avatar) ? 4 : 0;
            dot.layer.borderColor = [UIColor whiteColor].CGColor;
            [dot addTarget:self action:@selector(pickAvatar:) forControlEvents:UIControlEventTouchUpInside];
            [self.setup addSubview:dot];
        }
    } else {
        NSString *name = self.nameField.text.length ? self.nameField.text : ([notes() stringForKey:@"name"] ?: @"friend");
        title.text = [NSString stringWithFormat:@"You're all set,\n%@!", name]; title.numberOfLines = 0;
        title.font = [UIFont systemFontOfSize:34 weight:UIFontWeightHeavy];
        sub.text = @"Welcome to A8OS.";
    }

    title.numberOfLines = 0;
    title.frame = CGRectMake(20, cy - 170, self.setup.bounds.size.width - 40, 130);
    [self.setup addSubview:title];
    sub.frame = CGRectMake(40, cy - 56, self.setup.bounds.size.width - 80, 60);
    [self.setup addSubview:sub];

    UIButton *go = [self pill:(self.step == 0 ? @"Get Started" : self.step == 3 ? @"Enter A8OS" : @"Next")];
    [go sizeToFit];
    go.frame = CGRectMake(cx - go.frame.size.width / 2 - 44, self.setup.bounds.size.height - 140, go.frame.size.width + 88, 56);
    [self.setup addSubview:go];

    self.setup.alpha = 0;
    [UIView animateWithDuration:0.35 animations:^{ self.setup.alpha = 1; }];
}

- (void)pickAvatar:(UIButton *)b { self.avatar = b.tag - 100; [self drawStep]; }

- (BOOL)textFieldShouldReturn:(UITextField *)tf { [tf resignFirstResponder]; [self nextStep]; return NO; }

- (void)nextStep {
    if (self.step == 1) {
        NSString *n = [self.nameField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        [notes() setObject:(n.length ? n : @"friend") forKey:@"name"];
        [self.nameField resignFirstResponder];
    }
    if (self.step == 2) [notes() setInteger:self.avatar forKey:@"avatar"];
    if (self.step >= 3) { [self finishSetup]; return; }
    self.step++;
    [self drawStep];
}

- (void)finishSetup {
    [notes() setBool:YES forKey:@"setupDone"]; [notes() synchronize];
    [self refreshHello];
    [UIView animateWithDuration:0.6 animations:^{ self.setup.alpha = 0; } completion:^(BOOL f){ [self.setup removeFromSuperview]; self.setup = nil; }];
}

@end

#pragma mark - Moving A8OS into SpringBoard's home screen

@interface A8Mount : NSObject
@property (nonatomic, strong) A8Overlay *overlay;
@end
@implementation A8Mount
+ (instancetype)shared { static A8Mount *o; static dispatch_once_t once; dispatch_once(&once, ^{ o = [A8Mount new]; }); return o; }
- (void)moveInto:(UIView *)view {
    if (!view) return;
    if (!self.overlay) self.overlay = [[A8Overlay alloc] initWithFrame:view.bounds];
    self.overlay.frame = view.bounds;
    self.overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    if (self.overlay.superview != view) [view addSubview:self.overlay];
    [view bringSubviewToFront:self.overlay];
}
@end

static void A8Hook(Class c, SEL s, IMP (^wrap)(IMP old)) {
    Method m = class_getInstanceMethod(c, s); if (!m) return;
    IMP now = wrap(method_getImplementation(m));
    if (!class_addMethod(c, s, now, method_getTypeEncoding(m))) method_setImplementation(m, now);
}

__attribute__((constructor)) static void A8Start(void) {
    @autoreleasepool {
        // 1) Put A8OS over the home screen, and hide Apple's status bar there.
        for (NSString *name in @[@"SBHomeScreenViewController", @"SBRootFolderController"]) {
            Class c = NSClassFromString(name); if (!c || ![c isSubclassOfClass:UIViewController.class]) continue;
            SEL seen = @selector(viewDidAppear:);
            A8Hook(c, seen, ^IMP(IMP old) { return imp_implementationWithBlock(^(UIViewController *me, BOOL slowly) {
                ((void (*)(id, SEL, BOOL))old)(me, seen, slowly);
                [A8Mount.shared moveInto:me.view];
                [me setNeedsStatusBarAppearanceUpdate];
            }); });
            SEL hidden = @selector(prefersStatusBarHidden);
            A8Hook(c, hidden, ^IMP(IMP old) { (void)old; return imp_implementationWithBlock(^BOOL(UIViewController *me) { (void)me; return YES; }); });
        }

        // 2) Hide the old iOS floating dock.
        for (NSString *name in @[@"SBFloatingDockView", @"SBDockView"]) {
            Class c = NSClassFromString(name); if (!c) continue;
            SEL ls = @selector(layoutSubviews);
            A8Hook(c, ls, ^IMP(IMP old) { return imp_implementationWithBlock(^(UIView *me) {
                ((void (*)(id, SEL))old)(me, ls);
                me.hidden = YES;
            }); });
        }

        // 3) Give Control Center our Liquid Glass colour wash (toggles keep working).
        Class cc = NSClassFromString(@"CCUIControlCenterViewController");
        if (cc) {
            SEL seen = @selector(viewDidAppear:);
            A8Hook(cc, seen, ^IMP(IMP old) { return imp_implementationWithBlock(^(UIViewController *me, BOOL slowly) {
                ((void (*)(id, SEL, BOOL))old)(me, seen, slowly);
                if ([me.view viewWithTag:8080]) return;
                UIView *wash = [[UIView alloc] initWithFrame:me.view.bounds];
                wash.tag = 8080; wash.userInteractionEnabled = NO;
                wash.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                CAGradientLayer *g = [CAGradientLayer layer]; g.frame = me.view.bounds;
                g.colors = @[ (id)[A8Teal() colorWithAlphaComponent:0.30].CGColor,
                              (id)[A8Lime() colorWithAlphaComponent:0.14].CGColor,
                              (id)[A8Purple() colorWithAlphaComponent:0.26].CGColor ];
                g.startPoint = CGPointMake(0, 0); g.endPoint = CGPointMake(1, 1);
                [wash.layer addSublayer:g];
                [me.view addSubview:wash];
            }); });
        }
    }
}
