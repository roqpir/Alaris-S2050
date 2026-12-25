#import <Cocoa/Cocoa.h>
#import <PDFKit/PDFKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import "Example.h"

@interface ScanApp : NSObject <NSApplicationDelegate, NSWindowDelegate>
@property NSWindow *window;
@property NSUserDefaults *defaults;
@property NSPopUpButton *profile;
@property NSButton *autoOpen, *importButton, *previous, *next;
@property NSTextField *estimate, *counter;
@property PDFView *preview;
@property NSImageView *guide;
@property NSTextField *statusLabel, *destinationLabel;
@property NSButton *startButton, *cancelButton, *openButton, *folderButton, *logButton;
@property NSPopUpButton *dpiChoice, *modeChoice;
@property NSButton *paperCleanup, *edgeCleanup;
@property NSProgressIndicator *progress;
@property NSTask *task;
@property NSURL *destination, *job, *resultURL, *logURL;
@property NSInteger pages;
@property BOOL cancelling, terminating, saving;
@property NSString *problem;
- (void)buildWindow;
@end

@implementation ScanApp
- (NSTextField *)label:(NSString *)text frame:(NSRect)frame size:(CGFloat)size {
    NSTextField *label=[NSTextField wrappingLabelWithString:text];
    label.frame=frame; label.font=[NSFont systemFontOfSize:size];
    [self.window.contentView addSubview:label]; return label;
}
- (NSButton *)button:(NSString *)title frame:(NSRect)frame action:(SEL)action {
    NSButton *b=[NSButton buttonWithTitle:title target:self action:action];
    b.frame=frame; b.bezelStyle=NSBezelStyleRounded;
    [self.window.contentView addSubview:b]; return b;
}
- (void)heading:(NSString *)text x:(CGFloat)x y:(CGFloat)y {
    NSTextField *field=[self label:text frame:NSMakeRect(x,y,230,21) size:14];
    field.font=[NSFont systemFontOfSize:14 weight:NSFontWeightSemibold];
}
- (NSButton *)check:(NSString *)title y:(CGFloat)y {
    NSButton *item=[NSButton checkboxWithTitle:title target:self action:@selector(settingsChanged:)];
    item.frame=NSMakeRect(26,y,306,23);
    [self.window.contentView addSubview:item];
    return item;
}
- (NSPopUpButton *)choice:(NSArray *)titles y:(CGFloat)y {
    NSPopUpButton *item=[[NSPopUpButton alloc] initWithFrame:NSMakeRect(127,y,201,28) pullsDown:NO];
    [item addItemsWithTitles:titles];
    item.target=self; item.action=@selector(settingsChanged:);
    [self.window.contentView addSubview:item];
    return item;
}
- (void)buildWindow {
    self.window=[[NSWindow alloc] initWithContentRect:NSMakeRect(0,0,792,590)
        styleMask:NSWindowStyleMaskTitled|NSWindowStyleMaskClosable|NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    self.window.title=@"S2050 Scan"; self.window.delegate=self;
    self.window.releasedWhenClosed=NO;
    NSBox *base=[NSBox new]; base.boxType=NSBoxCustom;
    base.frame=self.window.contentView.bounds; base.borderWidth=0;
    base.fillColor=NSColor.windowBackgroundColor;
    [self.window.contentView addSubview:base];
    NSBox *background=[NSBox new]; background.boxType=NSBoxCustom;
    background.frame=NSMakeRect(350,0,442,590); background.borderWidth=0;
    background.fillColor=NSColor.controlBackgroundColor;
    [self.window.contentView addSubview:background];
    NSImageView *icon=[NSImageView imageViewWithImage:NSApp.applicationIconImage];
    icon.frame=NSMakeRect(20,514,54,54); [self.window.contentView addSubview:icon];
    NSTextField *title=[self label:@"S2050 Scan" frame:NSMakeRect(81,536,164,29) size:22];
    title.font=[NSFont systemFontOfSize:22 weight:NSFontWeightBold];
    [self label:@"A4  ·  Vorderseite  ·  PDF" frame:NSMakeRect(82,514,205,20) size:12].textColor=NSColor.secondaryLabelColor;
    NSButton *help=[self button:@"Hilfe" frame:NSMakeRect(270,531,55,26) action:@selector(help:)];
    help.bezelStyle=NSBezelStyleHelpButton; help.title=@""; help.toolTip=@"Einrichtung und Arbeitsdateien";
    [self heading:@"Scanprofil" x:26 y:466];
    self.profile=[self choice:@[@"Schnell",@"Dokument",@"Farbe",@"Foto",@"Text · Schwarzweiß",@"Eigene Einstellungen"] y:464];
    self.profile.action=@selector(applyProfile:);
    [self label:@"Auflösung" frame:NSMakeRect(26,422,100,21) size:13];
    self.dpiChoice=[self choice:@[@"150 dpi",@"300 dpi",@"600 dpi"] y:419];
    for (NSInteger i=0;i<3;i++) [self.dpiChoice itemAtIndex:i].tag=[@[@150,@300,@600][i] integerValue];
    [self label:@"Farbmodus" frame:NSMakeRect(26,385,100,21) size:13];
    self.modeChoice=[self choice:@[@"Graustufen",@"Farbe",@"Schwarzweiß"] y:382];
    for (NSInteger i=0;i<3;i++) [self.modeChoice itemAtIndex:i].representedObject=@[@"gray",@"color",@"bw"][i];
    self.estimate=[self label:@"" frame:NSMakeRect(26,352,306,19) size:12];
    self.estimate.toolTip=@"Schätzung für Rohdaten und TIFF pro A4-Seite, ohne PDF und Protokoll.";
    [self heading:@"Bildkorrektur" x:26 y:308];
    self.paperCleanup=[self check:@"Papierhintergrund aufhellen" y:279];
    self.paperCleanup.toolTip=@"Bei Fotos und hellgrauen Flächen ausschalten.";
    self.edgeCleanup=[self check:@"Schwarzen Scanrand entfernen" y:251];
    self.edgeCleanup.toolTip=@"Bei randfüllenden Vorlagen ausschalten.";
    [self heading:@"Nach dem Scan" x:26 y:205];
    self.autoOpen=[self check:@"PDF automatisch öffnen" y:176];
    self.autoOpen.toolTip=@"Öffnet nur erfolgreich gespeicherte PDFs in der Standard-App.";
    self.statusLabel=[self label:@"Bereit für bis zu 100 Seiten." frame:NSMakeRect(26,87,300,75) size:13];
    self.progress=[[NSProgressIndicator alloc] initWithFrame:NSMakeRect(26,76,298,8)];
    self.progress.style=NSProgressIndicatorStyleBar; self.progress.indeterminate=YES;
    self.progress.hidden=YES; [self.window.contentView addSubview:self.progress];
    self.startButton=[self button:@"Scan starten" frame:NSMakeRect(24,22,182,42) action:@selector(start:)];
    self.startButton.bezelColor=NSColor.systemTealColor;
    self.startButton.controlSize=NSControlSizeLarge; self.startButton.keyEquivalent=@"\r";
    self.cancelButton=[self button:@"Abbrechen" frame:NSMakeRect(216,22,110,42) action:@selector(cancel:)];
    self.cancelButton.controlSize=NSControlSizeLarge; self.cancelButton.keyEquivalent=@"\033";
    self.cancelButton.enabled=NO;
    [self heading:@"Vorschau" x:374 y:544];
    self.importButton=[self button:@"PDF laden …" frame:NSMakeRect(642,539,132,31) action:@selector(loadPDF:)];
    self.preview=[[PDFView alloc] initWithFrame:NSMakeRect(374,112,394,411)];
    self.preview.displayMode=kPDFDisplaySinglePage; self.preview.autoScales=YES;
    self.preview.backgroundColor=NSColor.windowBackgroundColor;
    [self.window.contentView addSubview:self.preview];
    self.previous=[self button:@"‹" frame:NSMakeRect(482,78,40,29) action:@selector(turn:)];
    self.next=[self button:@"›" frame:NSMakeRect(620,78,40,29) action:@selector(turn:)];
    self.previous.toolTip=@"Vorherige Seite"; self.next.toolTip=@"Nächste Seite";
    self.counter=[self label:@"" frame:NSMakeRect(524,81,94,20) size:12];
    self.counter.alignment=NSTextAlignmentCenter;
    self.destinationLabel=[self label:@"" frame:NSMakeRect(374,62,394,17) size:12];
    self.destinationLabel.textColor=NSColor.secondaryLabelColor;
    self.destinationLabel.maximumNumberOfLines=1;
    self.destinationLabel.lineBreakMode=NSLineBreakByTruncatingMiddle;
    self.openButton=[self button:@"PDF öffnen" frame:NSMakeRect(368,18,125,32) action:@selector(openPDF:)];
    self.folderButton=[self button:@"Im Finder zeigen" frame:NSMakeRect(495,18,151,32) action:@selector(showFolder:)];
    self.logButton=[self button:@"Protokoll" frame:NSMakeRect(647,18,127,32) action:@selector(openLog:)];
    self.openButton.enabled=self.folderButton.enabled=self.logButton.enabled=NO;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(pageChanged:) name:PDFViewPageChangedNotification object:self.preview];
    [self restoreSettings];
    [self showExample];
    [self.window center];
}
- (void)help:(id)sender {
    (void)sender;
    NSAlert *alert=[NSAlert new]; alert.messageText=@"S2050 einrichten";
    alert.informativeText=@"1. Scanner einschalten, per USB verbinden und andere Scanprogramme schließen.\n\n2. Bis zu 100 A4-Blätter einlegen. Nur die Vorderseite wird gescannt.\n\n3. Profil wählen, „Scan starten“ drücken und den Zielort bestimmen. Der Scan endet bei leerem Einzug.\n\nEsc bricht ab. Fertige Seiten bleiben nach Möglichkeit als Teil-PDF erhalten. Rohdaten, TIFFs und Protokolle bleiben lokal unter ~/Library/Application Support/S2050 Scan/Scans/.\n\nOhne Scanner kannst du über „PDF laden“ eine Datei ansehen.";
    [alert beginSheetModalForWindow:self.window completionHandler:nil];
}
- (NSArray *)profiles {
    return @[@[@0,@0,@YES,@YES],@[@1,@0,@YES,@YES],@[@1,@1,@YES,@YES],
             @[@2,@1,@NO,@NO],@[@1,@2,@YES,@YES]];
}
- (void)setOptions:(NSArray *)values {
    BOOL valid=values.count==4;
    for (id value in values) if (![value isKindOfClass:NSNumber.class]) valid=NO;
    if (!valid || [values[0] unsignedIntegerValue]>2 || [values[1] unsignedIntegerValue]>2)
        values=self.profiles.firstObject;
    [self.dpiChoice selectItemAtIndex:[values[0] integerValue]];
    [self.modeChoice selectItemAtIndex:[values[1] integerValue]];
    self.paperCleanup.state=[values[2] boolValue];
    self.edgeCleanup.state=[values[3] boolValue];
}
- (void)applyProfile:(id)sender {
    NSInteger index=self.profile.indexOfSelectedItem;
    if (index==5) {
        NSArray *custom=[self.defaults arrayForKey:@"custom"];
        if (custom) [self setOptions:custom];
    } else [self setOptions:self.profiles[index]];
    [self settingsChanged:sender];
}
- (void)restoreSettings {
    NSArray *values=[self.defaults arrayForKey:@"options"];
    [self setOptions:values?:self.profiles.firstObject];
    self.autoOpen.state=[self.defaults boolForKey:@"openAfterSave"];
    [self settingsChanged:nil];
}
- (void)settingsChanged:(id)sender {
    NSArray *values=@[@(self.dpiChoice.indexOfSelectedItem),@(self.modeChoice.indexOfSelectedItem),
                      @(self.paperCleanup.state),@(self.edgeCleanup.state)];
    NSUInteger index=[self.profiles indexOfObject:values];
    [self.profile selectItemAtIndex:index==NSNotFound?5:index];
    if (sender) {
        [self.defaults setObject:values forKey:@"options"];
        if (index==NSNotFound) [self.defaults setObject:values forKey:@"custom"];
        [self.defaults setBool:self.autoOpen.state forKey:@"openAfterSave"];
    }
    [self.profile itemAtIndex:5].enabled=[self.defaults arrayForKey:@"custom"]!=nil;
    self.profile.autoenablesItems=NO;
    NSInteger dpi=self.dpiChoice.selectedItem.tag, mode=self.modeChoice.indexOfSelectedItem;
    double mb=1240.0*1754*(dpi/150)*(dpi/150)*(mode==1?6:mode==2?1.125:2)/1e6;
    self.estimate.stringValue=[NSString stringWithFormat:@"Arbeitsdateien · ca. %.0f MB pro Seite",ceil(mb)];
    self.estimate.textColor=mb>100?NSColor.systemOrangeColor:NSColor.secondaryLabelColor;
}
- (void)showExample {
    ExamplePage *page=[[ExamplePage alloc] initWithFrame:NSMakeRect(0,0,595,842)];
    NSWindow *canvas=[[NSWindow alloc] initWithContentRect:page.bounds styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    canvas.contentView=page;
    NSData *data=[page dataWithPDFInsideRect:page.bounds];
    canvas.contentView=nil;
    __attribute__((objc_precise_lifetime)) PDFDocument *example=[[PDFDocument alloc] initWithData:data];
    PDFPage *first=[example pageAtIndex:0];
    self.guide=[NSImageView imageViewWithImage:[first thumbnailOfSize:NSMakeSize(595,842) forBox:kPDFDisplayBoxMediaBox]];
    self.guide.frame=NSInsetRect(self.preview.frame,0,4);
    self.guide.imageScaling=NSImageScaleProportionallyUpOrDown;
    [self.window.contentView addSubview:self.guide];
    self.preview.hidden=YES;
    self.destinationLabel.stringValue=@"Beispiel · Kurzanleitung";
    self.previous.enabled=self.next.enabled=NO;
    self.counter.stringValue=@"1 von 1";
}
- (void)pageChanged:(NSNotification *)note {
    (void)note;
    PDFDocument *doc=self.preview.document;
    PDFPage *page=self.preview.currentPage;
    self.counter.stringValue=page?[NSString stringWithFormat:@"%lu von %lu",
        (unsigned long)[doc indexForPage:page]+1,(unsigned long)doc.pageCount]:@"";
    self.previous.enabled=self.preview.canGoToPreviousPage;
    self.next.enabled=self.preview.canGoToNextPage;
}
- (void)turn:(id)sender {
    if (sender==self.previous) [self.preview goToPreviousPage:nil];
    else [self.preview goToNextPage:nil];
}
- (BOOL)displayFile:(NSURL *)url {
    PDFDocument *doc=[[PDFDocument alloc] initWithURL:url];
    if ([doc isLocked] || !doc.pageCount) return NO;
    self.guide.hidden=YES; self.preview.hidden=NO;
    self.preview.document=doc;
    self.preview.autoScales=YES;
    [self pageChanged:nil];
    self.resultURL=url;
    self.openButton.enabled=self.folderButton.enabled=YES;
    self.destinationLabel.toolTip=self.destinationLabel.stringValue=url.path;
    return YES;
}
- (void)loadPDF:(id)sender {
    (void)sender;
    NSOpenPanel *panel=NSOpenPanel.openPanel;
    panel.allowedContentTypes=@[UTTypePDF];
    [panel beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse response) {
        if (response!=NSModalResponseOK) return;
        if (![self displayFile:panel.URL]) {
            self.statusLabel.stringValue=@"Das PDF ist gesperrt oder nicht lesbar."; return;
        }
        self.statusLabel.stringValue=@"PDF zur Ansicht geladen. Die Datei bleibt unverändert.";
        self.logButton.enabled=NO;
    }];
}
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    (void)note; [self buildWindow];
    NSMenu *menu=[NSMenu new]; NSMenuItem *appItem=[NSMenuItem new];
    [menu addItem:appItem]; NSMenu *appMenu=[NSMenu new];
    [appMenu addItemWithTitle:@"S2050 Scan beenden" action:@selector(terminate:) keyEquivalent:@"q"];
    appItem.submenu=appMenu; NSApp.mainMenu=menu;
    [self.window makeKeyAndOrderFront:nil]; [NSApp activateIgnoringOtherApps:YES];
}
- (void)start:(id)sender {
    (void)sender; if (self.task || self.saving) return;
    NSSavePanel *panel=[NSSavePanel savePanel];
    panel.title=@"Scan als PDF speichern"; panel.allowedContentTypes=@[UTTypePDF];
    panel.canCreateDirectories=YES;
    NSDateFormatter *date=[NSDateFormatter new]; date.dateFormat=@"yyyy-MM-dd_HH-mm-ss";
    panel.nameFieldStringValue=[NSString stringWithFormat:@"Scan_%@.pdf",[date stringFromDate:NSDate.date]];
    [panel beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse response) {
        if (response==NSModalResponseOK) { self.destination=panel.URL; [self runScan]; }
    }];
}
- (void)runScan {
    NSFileManager *fm=NSFileManager.defaultManager; NSError *error=nil;
    NSURL *support=[fm URLForDirectory:NSApplicationSupportDirectory inDomain:NSUserDomainMask appropriateForURL:nil create:YES error:&error];
    if (!support) { self.statusLabel.stringValue=@"Arbeitsordner konnte nicht angelegt werden."; return; }
    NSURL *job=[[[support URLByAppendingPathComponent:@"S2050 Scan/Scans" isDirectory:YES]
        URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES] standardizedURL];
    if (![fm createDirectoryAtURL:job withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:&error]) {
        self.statusLabel.stringValue=@"Arbeitsordner konnte nicht angelegt werden."; return;
    }
    NSURL *logURL=[job URLByAppendingPathComponent:@"scan.log"];
    if (![fm createFileAtPath:logURL.path contents:nil attributes:@{NSFilePosixPermissions:@0600}]) {
        self.statusLabel.stringValue=@"Protokoll konnte nicht angelegt werden."; return;
    }
    NSFileHandle *log=[NSFileHandle fileHandleForWritingToURL:logURL error:&error];
    if (!log) { self.statusLabel.stringValue=@"Protokoll konnte nicht geöffnet werden."; return; }
    self.job=job; self.logURL=logURL; self.problem=nil;
    NSTask *task=[NSTask new];
    task.executableURL=[NSBundle.mainBundle.bundleURL URLByAppendingPathComponent:@"Contents/MacOS/s2050-probe"];
    task.arguments=@[@"--scan-stack",[[self.job URLByAppendingPathComponent:@"pages" isDirectory:YES] path],
        @"--dpi",[NSString stringWithFormat:@"%ld",(long)self.dpiChoice.selectedItem.tag],
        @"--mode",self.modeChoice.selectedItem.representedObject,
        @"--paper-cleanup",self.paperCleanup.state==NSControlStateValueOn?@"on":@"off",
        @"--edge-cleanup",self.edgeCleanup.state==NSControlStateValueOn?@"on":@"off"];
    NSPipe *pipe=[NSPipe pipe]; task.standardOutput=pipe; task.standardError=pipe;
    self.logButton.title=@"Protokoll";
    self.importButton.enabled=self.profile.enabled=self.autoOpen.enabled=NO;
    self.guide.hidden=YES; self.preview.hidden=NO;
    self.preview.document=nil; [self pageChanged:nil];
    self.task=task; self.pages=0; self.cancelling=NO; self.resultURL=nil;
    self.startButton.enabled=NO; self.cancelButton.enabled=YES;
    self.dpiChoice.enabled=self.modeChoice.enabled=NO;
    self.paperCleanup.enabled=self.edgeCleanup.enabled=NO;
    self.openButton.enabled=NO; self.folderButton.enabled=self.logButton.enabled=YES;
    self.destinationLabel.toolTip=self.destinationLabel.stringValue=self.destination.path;
    self.statusLabel.toolTip=nil;
    self.statusLabel.stringValue=@"Scanner wird verbunden …";
    self.progress.hidden=NO; [self.progress startAnimation:nil];
    if (![task launchAndReturnError:&error]) {
        NSData *message=[[NSString stringWithFormat:@"Startfehler: %@\n",error.localizedDescription] dataUsingEncoding:NSUTF8StringEncoding];
        self.problem=@"Scanprogramm konnte nicht gestartet werden.";
        [log writeData:message error:NULL]; [log closeAndReturnError:NULL]; [self finished:1]; return;
    }
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSMutableData *pending=[NSMutableData data];
        BOOL logFailed=NO;
        @try {
            while (YES) {
                NSData *data=[pipe.fileHandleForReading readDataOfLength:4096]; if (!data.length) break;
                if (!logFailed && ![log writeData:data error:NULL]) logFailed=YES;
                [pending appendData:data];
                NSRange newline;
                while ((newline=[pending rangeOfData:[NSData dataWithBytes:"\n" length:1] options:0 range:NSMakeRange(0,pending.length)]).location!=NSNotFound) {
                    NSData *lineData=[pending subdataWithRange:NSMakeRange(0,newline.location)];
                    NSString *line=[[NSString alloc] initWithData:lineData encoding:NSUTF8StringEncoding];
                    [pending replaceBytesInRange:NSMakeRange(0,newline.location+1) withBytes:NULL length:0];
                    if (line) dispatch_async(dispatch_get_main_queue(),^{ [self consume:line]; });
                }
            }
        } @catch (NSException *exception) {
            (void)exception; if (task.running) [task terminate];
        }
        [pipe.fileHandleForReading closeFile]; [task waitUntilExit];
        if (![log synchronizeAndReturnError:NULL]) logFailed=YES;
        if (![log closeAndReturnError:NULL]) logFailed=YES;
        int code=task.terminationStatus;
        dispatch_async(dispatch_get_main_queue(),^{
            if (logFailed) self.logButton.title=@"Log lückenhaft";
            [self finished:code];
        });
    });
}
- (void)consume:(NSString *)line {
    if ([line isEqualToString:@"SCAN_MISSING"]) self.problem=@"Kein S2050 gefunden. Strom und USB-Kabel prüfen.";
    else if ([line isEqualToString:@"SCAN_MULTIPLE"]) self.problem=@"Bitte nur einen S2050 per USB anschließen.";
    else if ([line hasPrefix:@"STACK_EMPTY "]) self.problem=@"Einzug leer. Papier einlegen und erneut starten.";
    else if ([line hasPrefix:@"STACK_LIMIT "]) self.problem=@"100 Seiten erreicht. Rest separat scannen.";
    else if ([line containsString:@"Power-cycle"]) self.problem=@"Scanner vor dem nächsten Scan aus- und einschalten.";
    else if ([line hasPrefix:@"PDF_START "] && !self.cancelling)
        self.statusLabel.stringValue=@"PDF wird erstellt …";
    else if ([line hasPrefix:@"PAGE_SAVED "]) {
        self.pages=[[line substringFromIndex:11] integerValue];
        if (!self.cancelling) self.statusLabel.stringValue=[NSString stringWithFormat:@"%ld Seite%@ gesichert · Einzug wird geprüft …",(long)self.pages,self.pages==1?@"":@"n"];
    } else if ([line hasPrefix:@"PAGE_START "] && !self.cancelling) {
        self.statusLabel.stringValue=[NSString stringWithFormat:@"Seite %ld wird gescannt …",(long)[[line substringFromIndex:11] integerValue]];
    }
}
- (BOOL)publish:(NSURL *)source error:(NSError **)error {
    NSFileManager *fm=NSFileManager.defaultManager;
    NSURL *temporary=[[self.destination URLByDeletingLastPathComponent] URLByAppendingPathComponent:[NSString stringWithFormat:@".s2050-%@.pdf",NSUUID.UUID.UUIDString]];
    if (![fm copyItemAtURL:source toURL:temporary error:error]) return NO;
    BOOL ok;
    if ([fm fileExistsAtPath:self.destination.path])
        ok=[fm replaceItemAtURL:self.destination withItemAtURL:temporary backupItemName:nil options:0 resultingItemURL:NULL error:error];
    else ok=[fm moveItemAtURL:temporary toURL:self.destination error:error];
    if (!ok) [fm removeItemAtURL:temporary error:NULL];
    return ok;
}
- (void)endJob {
    self.saving=NO;
    self.importButton.enabled=self.profile.enabled=self.autoOpen.enabled=YES;
    if (self.resultURL && self.preview) [self displayFile:self.resultURL];
    self.startButton.enabled=YES;
    self.dpiChoice.enabled=self.modeChoice.enabled=YES;
    self.paperCleanup.enabled=self.edgeCleanup.enabled=YES;
    [self.progress stopAnimation:nil]; self.progress.hidden=YES;
    self.openButton.enabled=self.resultURL!=nil;
    self.destinationLabel.toolTip=self.destinationLabel.stringValue=(self.resultURL?:self.job).path;
    if (self.terminating) [NSApp replyToApplicationShouldTerminate:YES];
}
- (void)finished:(int)code {
    self.task=nil; self.cancelButton.enabled=NO;
    // A click can arrive after the process exits but before its completion callback.
    BOOL incomplete=code!=0 || self.cancelling;
    NSURL *pages=[self.job URLByAppendingPathComponent:@"pages" isDirectory:YES];
    NSURL *pdf=[pages URLByAppendingPathComponent:incomplete?@"scan-partial.pdf":@"scan.pdf"];
    PDFDocument *document=[[PDFDocument alloc] initWithURL:pdf];
    if (incomplete && !document.pageCount) {
        pdf=[pages URLByAppendingPathComponent:@"scan.pdf"];
        document=[[PDFDocument alloc] initWithURL:pdf];
    }
    if (!document.pageCount) {
        self.statusLabel.stringValue=self.problem ?: (self.cancelling?@"Abgebrochen. Kein PDF erstellt.":
            (self.pages?@"PDF fehlt. Gesicherte TIFF-Seiten im Arbeitsordner prüfen.":@"Kein PDF erstellt. USB und Protokoll prüfen."));
        [self endJob]; return;
    }
    self.resultURL=pdf;
    if (self.pages!=(NSInteger)document.pageCount) {
        self.statusLabel.stringValue=@"Seitenzahl stimmt nicht überein. Arbeitskopie prüfen. Ziel unverändert.";
        [self endJob]; return;
    }
    self.pages=document.pageCount;
    NSString *count=[NSString stringWithFormat:@"%ld Seite%@",(long)self.pages,self.pages==1?@"":@"n"];
    if (incomplete) {
        self.statusLabel.stringValue=[NSString stringWithFormat:@"%@ · %@ im Teil-PDF",self.problem?:(self.cancelling?@"Abgebrochen":@"Scanfehler"),count];
        [self endJob]; return;
    }
    self.saving=YES;
    self.statusLabel.stringValue=@"PDF wird gespeichert …";
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSError *error=nil;
        BOOL saved=[self publish:pdf error:&error];
        dispatch_async(dispatch_get_main_queue(),^{
            if (saved) {
                self.resultURL=self.destination;
                self.statusLabel.stringValue=[count stringByAppendingString:@" als PDF gespeichert."];
            } else {
                self.statusLabel.stringValue=@"Speichern fehlgeschlagen. Arbeitskopie über „PDF öffnen“ verfügbar.";
                self.statusLabel.toolTip=error.localizedDescription;
            }
            [self endJob];
            if (saved && !self.terminating && self.autoOpen.state==NSControlStateValueOn)
                [self openPDF:nil];
        });
    });
}
- (void)cancel:(id)sender {
    (void)sender; if (!self.task || self.cancelling) return;
    self.cancelling=YES; self.cancelButton.enabled=NO;
    self.statusLabel.stringValue=@"Wird beendet · fertige Seiten werden gesichert …";
    if (self.task.running) [self.task terminate];
}
- (void)openPDF:(id)sender { (void)sender; if (self.resultURL) [NSWorkspace.sharedWorkspace openURL:self.resultURL]; }
- (void)showFolder:(id)sender { (void)sender; NSURL *url=self.resultURL?:self.job; if (url) [NSWorkspace.sharedWorkspace activateFileViewerSelectingURLs:@[url]]; }
- (void)openLog:(id)sender { (void)sender; if (self.logURL) [NSWorkspace.sharedWorkspace openURL:self.logURL]; }
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    (void)sender; if (!self.task && !self.saving) return NSTerminateNow;
    self.terminating=YES; [self cancel:nil]; return NSTerminateLater;
}
- (BOOL)windowShouldClose:(NSWindow *)sender {
    (void)sender; if (self.task || self.saving) { [NSApp terminate:nil]; return NO; } return YES;
}
- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { (void)sender; return YES; }
@end

int main(int argc,const char **argv) {
    @autoreleasepool {
        if (argc==2 && !strcmp(argv[1],"--self-test")) {
            /* Headless tests for the bundled backend and atomic destination save. */
            NSFileManager *fm=NSFileManager.defaultManager;
            NSURL *root=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString] isDirectory:YES];
            NSError *error=nil;
            if (![fm createDirectoryAtURL:root withIntermediateDirectories:YES attributes:nil error:&error]) return 1;
            NSURL *source=[root URLByAppendingPathComponent:@"source.pdf"];
            NSData *bytes=[@"synthetic PDF bytes" dataUsingEncoding:NSUTF8StringEncoding];
            if (![bytes writeToURL:source options:NSDataWritingAtomic error:&error]) return 1;
            ScanApp *test=[ScanApp new]; test.destination=[root URLByAppendingPathComponent:@"destination.pdf"];
            if (![test publish:source error:&error] || ![[NSData dataWithContentsOfURL:test.destination] isEqual:bytes]) return 1;
            NSData *replacement=[@"second synthetic PDF" dataUsingEncoding:NSUTF8StringEncoding];
            if (![replacement writeToURL:source options:NSDataWritingAtomic error:&error] ||
                ![test publish:source error:&error] || ![[NSData dataWithContentsOfURL:test.destination] isEqual:replacement]) return 1;
            if ([test publish:[root URLByAppendingPathComponent:@"missing.pdf"] error:&error] ||
                ![[NSData dataWithContentsOfURL:test.destination] isEqual:replacement]) return 1;
            test.job=root;
            NSURL *pages=[root URLByAppendingPathComponent:@"pages" isDirectory:YES];
            if (![fm createDirectoryAtURL:pages withIntermediateDirectories:NO attributes:nil error:&error]) return 1;
            NSURL *pdf=[pages URLByAppendingPathComponent:@"scan.pdf"];
            CGContextRef context=CGPDFContextCreateWithURL((__bridge CFURLRef)pdf,NULL,NULL);
            if (!context) return 1;
            CGPDFContextBeginPage(context,NULL);
            CGPDFContextEndPage(context);
            CGPDFContextClose(context);
            CGContextRelease(context);
            [test consume:@"PAGE_SAVED 1"];
            [test cancel:nil]; // no active process
            if (test.cancelling || test.pages!=1) return 1;
            test.cancelling=YES;
            [test finished:0];
            if (test.saving || ![test.resultURL isEqual:pdf] ||
                ![[NSData dataWithContentsOfURL:test.destination] isEqual:replacement]) return 1;
            test.cancelling=NO; test.pages=2; test.resultURL=nil;
            [test finished:0];
            if (test.saving || ![test.resultURL isEqual:pdf]) return 1;
            [test consume:@"STACK_EMPTY No paper loaded."];
            if (![test.problem containsString:@"Einzug leer"]) return 1;
            test.problem=nil; test.pages=1; test.resultURL=nil;
            [test finished:0];
            NSDate *deadline=[NSDate dateWithTimeIntervalSinceNow:5];
            while (test.saving && deadline.timeIntervalSinceNow>0)
                [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
            if (test.saving || ![test.resultURL isEqual:test.destination] ||
                ![[NSData dataWithContentsOfURL:test.destination] isEqual:[NSData dataWithContentsOfURL:pdf]]) return 1;
            [fm removeItemAtURL:root error:NULL];
            NSTask *task=[NSTask new]; task.executableURL=[NSBundle.mainBundle.bundleURL URLByAppendingPathComponent:@"Contents/MacOS/s2050-probe"];
            task.arguments=@[@"--help"]; NSPipe *pipe=[NSPipe pipe];task.standardOutput=pipe;task.standardError=pipe;
            if (![task launchAndReturnError:&error]) return 1;
            NSData *data=[pipe.fileHandleForReading readDataToEndOfFile];[task waitUntilExit];
            NSString *help=[[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (task.terminationStatus || ![help containsString:@"--scan-stack"]) return 1;
            puts("App self-test passed: bundled backend, new PDF save, replacement, failed-save preservation, late cancellation, page mismatch, empty feeder, background save.");return 0;
        }
        NSApplication *app=NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        __attribute__((objc_precise_lifetime)) ScanApp *delegate=[ScanApp new]; app.delegate=delegate;
        delegate.defaults=NSUserDefaults.standardUserDefaults;
        BOOL testUI=argc==2 && !strcmp(argv[1],"--ui-test");
        if (testUI || (argc==3 && !strcmp(argv[1],"--preview"))) {
            NSString *suite=NSUUID.UUID.UUIDString;
            delegate.defaults=[[NSUserDefaults alloc] initWithSuiteName:suite];
            NSApp.appearance=[NSAppearance appearanceNamed:getenv("PREVIEW_DARK")?NSAppearanceNameDarkAqua:NSAppearanceNameAqua];
            [delegate buildWindow];
            if (!delegate.guide.image) return 2;
            [delegate.profile selectItemAtIndex:3]; [delegate applyProfile:delegate.profile];
            if (delegate.dpiChoice.selectedItem.tag!=600 || delegate.paperCleanup.state ||
                delegate.edgeCleanup.state || delegate.modeChoice.indexOfSelectedItem!=1) return 3;
            delegate.autoOpen.state=NSControlStateValueOn;
            [delegate settingsChanged:delegate.autoOpen];
            [delegate setOptions:delegate.profiles.firstObject]; delegate.autoOpen.state=0;
            [delegate restoreSettings];
            if (delegate.profile.indexOfSelectedItem!=3 || !delegate.autoOpen.state) return 4;
            [delegate.defaults removePersistentDomainForName:suite];
            [delegate restoreSettings];
            if (testUI) {
                for (NSInteger i=0;i<5;i++) {
                    [delegate.profile selectItemAtIndex:i]; [delegate applyProfile:delegate.profile];
                    if (delegate.profile.indexOfSelectedItem!=i) return 5;
                }
                [delegate.dpiChoice selectItemAtIndex:2]; [delegate settingsChanged:delegate.dpiChoice];
                if (delegate.profile.indexOfSelectedItem!=5) return 6;
                [delegate.profile selectItemAtIndex:0]; [delegate applyProfile:delegate.profile];
                [delegate.profile selectItemAtIndex:5]; [delegate applyProfile:delegate.profile];
                if (delegate.dpiChoice.selectedItem.tag!=600 || delegate.modeChoice.indexOfSelectedItem!=2) return 7;
                [delegate.defaults removePersistentDomainForName:suite];
                NSURL *file=[NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]];
                CGContextRef sample=CGPDFContextCreateWithURL((__bridge CFURLRef)file,NULL,NULL);
                if (!sample) return 8;
                for (int i=0;i<2;i++) {
                    CGPDFContextBeginPage(sample,NULL);
                    CGContextFillRect(sample,CGRectMake(10,10,20+i*10,20));
                    CGPDFContextEndPage(sample);
                }
                CGPDFContextClose(sample); CGContextRelease(sample);
                if (![delegate displayFile:file]) return 8;
                [delegate turn:delegate.next];
                if (![delegate.counter.stringValue isEqual:@"2 von 2"] || delegate.next.enabled) return 9;
                [delegate turn:delegate.previous];
                if (![delegate.counter.stringValue isEqual:@"1 von 2"] || delegate.previous.enabled) return 10;
                [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.25]];
                [NSFileManager.defaultManager removeItemAtURL:file error:NULL];
                puts("UI tests passed: profiles, saved options, custom preset, two-page PDF navigation.");
                return 0;
            }
            if (getenv("PREVIEW_DARK")) {
                [delegate.profile selectItemAtIndex:3]; [delegate applyProfile:nil];
            }
            [NSApp activateIgnoringOtherApps:YES];
            [delegate.window makeKeyAndOrderFront:nil];
            [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.45]];
            NSView *view=delegate.window.contentView.superview;
            NSBitmapImageRep *bitmap=[view bitmapImageRepForCachingDisplayInRect:view.bounds];
            [view cacheDisplayInRect:view.bounds toBitmapImageRep:bitmap];
            NSData *png=[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            return [png writeToFile:[NSString stringWithUTF8String:argv[2]] atomically:YES]?0:1;
        }
        [app run];
    }
    return 0;
}
