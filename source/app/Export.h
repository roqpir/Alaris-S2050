#import <Vision/Vision.h>
#import <CoreText/CoreText.h>
#import <ImageIO/ImageIO.h>

typedef struct { BOOL ocr, skip, compact; } ExportOptions;
static NSString *suggestName(NSInteger style, NSString *profile, NSDate *date, NSString *token) {
    NSDateFormatter *formatter=[NSDateFormatter new];
    formatter.locale=[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.dateFormat=@"yyyy-MM-dd_HH-mm-ss";
    NSString *stamp=[formatter stringFromDate:date];
    if (!style) return [NSString stringWithFormat:@"Scan_%@.pdf",stamp];
    NSString *name=[profile stringByReplacingOccurrencesOfString:@" · " withString:@"-"];
    name=[name stringByReplacingOccurrencesOfString:@" " withString:@"-"];
    return [NSString stringWithFormat:@"%@_%@_%@.pdf",stamp,name,[token substringToIndex:8]];
}

// Render each page independently. Bound the longest side for unusually large input.
static CGImageRef renderPage(PDFPage *page, CGRect box, BOOL *blank) {
    CGFloat scale=MIN(200.0/72,3200/MAX(box.size.width,box.size.height));
    size_t w=ceil(box.size.width*scale),h=ceil(box.size.height*scale);
    CGColorSpaceRef rgb=CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx=CGBitmapContextCreate(NULL,w,h,8,w*4,rgb,kCGImageAlphaNoneSkipLast|kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(rgb);
    if (!ctx) return NULL;
    CGContextSetRGBFillColor(ctx,1,1,1,1);
    CGContextFillRect(ctx,CGRectMake(0,0,w,h));
    CGContextScaleCTM(ctx,w/box.size.width,h/box.size.height);
    [page drawWithBox:kPDFDisplayBoxCropBox toContext:ctx];
    if (blank) {
        const unsigned char *pixels=CGBitmapContextGetData(ctx);
        unsigned faint=0;
        *blank=YES;
        for (size_t i=0;i<w*h;i++) {
            const unsigned char *p=pixels+4*i;
            unsigned light=MIN(MIN(p[0],p[1]),p[2]);
            if (light<200 || (light<247 && ++faint>=8)) { *blank=NO; break; }
        }
    }
    CGImageRef image=CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    return image;
}
static CGImageRef jpegImage(CGImageRef image) {
    NSMutableData *data=[NSMutableData data];
    CGImageDestinationRef dest=CGImageDestinationCreateWithData((__bridge CFMutableDataRef)data,CFSTR("public.jpeg"),1,NULL);
    if (!dest) return NULL;
    NSDictionary *options=@{(__bridge NSString *)kCGImageDestinationLossyCompressionQuality:@0.78};
    CGImageDestinationAddImage(dest,image,(__bridge CFDictionaryRef)options);
    BOOL ok=CGImageDestinationFinalize(dest);
    CFRelease(dest);
    if (!ok) return NULL;
    CGDataProviderRef provider=CGDataProviderCreateWithCFData((__bridge CFDataRef)data);
    if (!provider) return NULL;
    CGImageRef result=CGImageCreateWithJPEGDataProvider(provider,NULL,true,kCGRenderingIntentDefault);
    CGDataProviderRelease(provider);
    return result;
}
static BOOL addSearchText(CGContextRef ctx, CGImageRef image, CGRect box) {
    VNRecognizeTextRequest *request=[VNRecognizeTextRequest new];
    request.recognitionLevel=VNRequestTextRecognitionLevelAccurate;
    request.recognitionLanguages=@[@"de-DE",@"en-US"];
    VNImageRequestHandler *handler=[[VNImageRequestHandler alloc] initWithCGImage:image options:@{}];
    if (![handler performRequests:@[request] error:NULL]) return NO;
    for (VNRecognizedTextObservation *item in request.results) {
        NSString *text=[item topCandidates:1].firstObject.string;
        if (!text.length) continue;
        CGRect r=item.boundingBox;
        CGFloat height=r.size.height*box.size.height;
        if (height<=0 || r.size.width<=0) continue;
        NSAttributedString *string=[[NSAttributedString alloc] initWithString:text attributes:@{NSFontAttributeName:[NSFont systemFontOfSize:height]}];
        CTLineRef line=CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)string);
        CGFloat width=CTLineGetTypographicBounds(line,NULL,NULL,NULL);
        if (width>0) {
            CGContextSaveGState(ctx);
            CGContextSetTextDrawingMode(ctx,kCGTextInvisible);
            CGContextSetTextMatrix(ctx,CGAffineTransformIdentity);
            CGContextTranslateCTM(ctx,r.origin.x*box.size.width,r.origin.y*box.size.height+height*0.1);
            CGContextScaleCTM(ctx,r.size.width*box.size.width/width,1);
            CGContextSetTextPosition(ctx,0,0);
            CTLineDraw(line,ctx);
            CGContextRestoreGState(ctx);
        }
        CFRelease(line);
    }
    return YES;
}
static unsigned long long fileBytes(NSURL *url) {
    return [[NSFileManager.defaultManager attributesOfItemAtPath:url.path error:NULL] fileSize];
}
// Input stays available for recovery. A nil return must never be published.
static NSURL *processPDF(NSURL *input,NSURL *output,ExportOptions options,NSUInteger *skipped,
                         void (^progress)(NSUInteger,NSUInteger)) {
    *skipped=0;
    if (!options.ocr && !options.skip && !options.compact) return input;
    PDFDocument *doc=[[PDFDocument alloc] initWithURL:input];
    if (!doc.pageCount || doc.pageCount>100 || doc.isLocked || doc.isEncrypted || !doc.allowsCopying) return nil;
    CGContextRef ctx=NULL;
    BOOL failed=NO;
    NSUInteger written=0;
    for (NSUInteger i=0;i<doc.pageCount;i++) @autoreleasepool {
        if (progress) progress(i+1,doc.pageCount);
        PDFPage *page=[doc pageAtIndex:i];
        CGRect box=[page boundsForBox:kPDFDisplayBoxCropBox];
        box.origin=CGPointZero;
        if (page.rotation%180) box.size=CGSizeMake(box.size.height,box.size.width);
        if (!page.pageRef || CGRectIsEmpty(box) || !isfinite(box.size.width) || !isfinite(box.size.height)) { failed=YES; break; }
        BOOL blank=NO;
        CGImageRef image=renderPage(page,box,options.skip?&blank:NULL);
        if (!image) { failed=YES; break; }
        BOOL hasText=[page.string stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length>0;
        if (blank && !hasText && !page.annotations.count) {
            CGImageRelease(image); (*skipped)++; continue;
        }
        if (!ctx) ctx=CGPDFContextCreateWithURL((__bridge CFURLRef)output,&box,NULL);
        if (!ctx) { CGImageRelease(image); failed=YES; break; }
        NSData *bounds=[NSData dataWithBytes:&box length:sizeof(box)];
        NSDictionary *info=@{(__bridge NSString *)kCGPDFContextMediaBox:bounds};
        CGPDFContextBeginPage(ctx,(__bridge CFDictionaryRef)info);
        if (options.compact) {
            CGImageRef compressed=jpegImage(image);
            if (compressed) { CGContextDrawImage(ctx,box,compressed); CGImageRelease(compressed); }
            else failed=YES;
        } else {
            CGContextSaveGState(ctx);
            [page drawWithBox:kPDFDisplayBoxCropBox toContext:ctx];
            CGContextRestoreGState(ctx);
        }
        if (options.ocr && (options.compact || !hasText) && !addSearchText(ctx,image,box)) failed=YES;
        CGImageRelease(image);
        CGPDFContextEndPage(ctx);
        if (failed) break;
        written++;
    }
    if (ctx) { CGPDFContextClose(ctx); CGContextRelease(ctx); }
    if (failed || !written || written+*skipped!=doc.pageCount) return nil;
    PDFDocument *check=[[PDFDocument alloc] initWithURL:output];
    if (check.pageCount!=written || !fileBytes(output)) return nil;
    if (!*skipped && !options.ocr && (!options.compact || fileBytes(output)>=fileBytes(input))) return input;
    return output;
}
