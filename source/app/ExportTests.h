static int exportTests(void) {
    NSFileManager *fm=NSFileManager.defaultManager;
    NSURL *root=[fm.temporaryDirectory URLByAppendingPathComponent:NSUUID.UUID.UUIDString isDirectory:YES];
    if (![fm createDirectoryAtURL:root withIntermediateDirectories:NO attributes:nil error:NULL]) return 1;
    @try {
        NSDate *now=NSDate.date;
        NSString *name=suggestName(1,@"Text · Schwarzweiß",now,@"12345678abc");
        if (![name hasSuffix:@"_Text-Schwarzweiß_12345678.pdf"] ||
            [name isEqual:suggestName(1,@"Text · Schwarzweiß",now,@"87654321abc")] ||
            ![suggestName(0,@"Foto",now,@"12345678") hasPrefix:@"Scan_"]) return 2;
        NSURL *input=[root URLByAppendingPathComponent:@"input.pdf"];
        NSURL *out=[root URLByAppendingPathComponent:@"out.pdf"];
        CGRect box=CGRectMake(0,0,500,700);
        CGContextRef pdf=CGPDFContextCreateWithURL((__bridge CFURLRef)input,&box,NULL);
        CGColorSpaceRef rgb=CGColorSpaceCreateDeviceRGB();
        for (int i=0;i<4;i++) {
            CGPDFContextBeginPage(pdf,NULL);
            CGContextRef bitmap=CGBitmapContextCreate(NULL,1500,2100,8,6000,rgb,(CGBitmapInfo)kCGImageAlphaNoneSkipLast);
            CGContextSetGrayFillColor(bitmap,1,1);
            CGContextFillRect(bitmap,CGRectMake(0,0,1500,2100));
            if (i==0) {
                unsigned char *pixels=CGBitmapContextGetData(bitmap);
                for (int j=0;j<1500*2100;j++) {
                    memset(pixels+4*j,240+arc4random_uniform(16),3);
                }
                NSAttributedString *label=[[NSAttributedString alloc] initWithString:@"Rechnung Berlin 2026" attributes:@{NSFontAttributeName:[NSFont systemFontOfSize:100]}];
                CTLineRef line=CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)label);
                CGContextSetTextPosition(bitmap,110,1500); CTLineDraw(line,bitmap); CFRelease(line);
            } else if (i>=2) {
                CGContextSetGrayFillColor(bitmap,i==2?0.93:0,1);
                CGContextFillRect(bitmap,CGRectMake(55,1820,i==2?120:3,4));
            }
            CGImageRef image=CGBitmapContextCreateImage(bitmap);
            CGContextDrawImage(pdf,box,image);
            CGImageRelease(image); CGContextRelease(bitmap);
            CGPDFContextEndPage(pdf);
        }
        CGColorSpaceRelease(rgb); CGPDFContextClose(pdf); CGContextRelease(pdf);
        NSUInteger skipped=0;
        NSData *original=[NSData dataWithContentsOfURL:input];
        if (![processPDF(input,out,(ExportOptions){0},&skipped,nil) isEqual:input]) return 3;
        NSURL *result=processPDF(input,out,(ExportOptions){YES,YES,YES},&skipped,nil);
        if (!result) return 4;
        PDFDocument *doc=[[PDFDocument alloc] initWithURL:result];
        printf("Pages: %lu, skipped: %lu, bytes: %llu -> %llu, OCR: %s\n",(unsigned long)doc.pageCount,(unsigned long)skipped,fileBytes(input),fileBytes(out),doc.string.UTF8String);
        if (!result || doc.pageCount!=3 || skipped!=1 || fileBytes(out)>=fileBytes(input)) return 4;
        if (![doc.string containsString:@"Berlin"] || !CGRectEqualToRect([[doc pageAtIndex:0] boundsForBox:kPDFDisplayBoxMediaBox],box)) return 5;
        NSURL *only=[root URLByAppendingPathComponent:@"search.pdf"];
        if (!processPDF(input,only,(ExportOptions){YES,NO,NO},&skipped,nil)) return 6;
        PDFDocument *search=[[PDFDocument alloc] initWithURL:only];
        if (search.pageCount!=4 || ![search.string containsString:@"Berlin"]) return 7;
        PDFDocument *before=[[PDFDocument alloc] initWithURL:input];
        CGImageRef a=renderPage([before pageAtIndex:0],box,NULL);
        CGImageRef b=renderPage([search pageAtIndex:0],box,NULL);
        if (!a || !b) return 10;
        NSData *pixelsA=CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(a)));
        NSData *pixelsB=CFBridgingRelease(CGDataProviderCopyData(CGImageGetDataProvider(b)));
        CGImageRelease(a); CGImageRelease(b);
        if (![pixelsA isEqual:pixelsB]) { puts("Visible OCR page changed"); return 11; }
        NSURL *small=processPDF(input,[root URLByAppendingPathComponent:@"small.pdf"],(ExportOptions){NO,NO,YES},&skipped,nil);
        if (!small || fileBytes(small)>=fileBytes(input) || [[[PDFDocument alloc] initWithURL:small] pageCount]!=4) return 12;
        NSURL *filtered=processPDF(input,[root URLByAppendingPathComponent:@"filtered.pdf"],(ExportOptions){NO,YES,NO},&skipped,nil);
        if (!filtered || skipped!=1 || [[[PDFDocument alloc] initWithURL:filtered] pageCount]!=3) return 13;
        NSURL *empty=[root URLByAppendingPathComponent:@"blank.pdf"];
        pdf=CGPDFContextCreateWithURL((__bridge CFURLRef)empty,&box,NULL);
        CGPDFContextBeginPage(pdf,NULL); CGPDFContextEndPage(pdf); CGPDFContextClose(pdf); CGContextRelease(pdf);
        if (processPDF(empty,[root URLByAppendingPathComponent:@"none.pdf"],(ExportOptions){NO,YES,NO},&skipped,nil) || skipped!=1) return 8;
        if (![processPDF(empty,[root URLByAppendingPathComponent:@"larger.pdf"],(ExportOptions){NO,NO,YES},&skipped,nil) isEqual:empty]) return 14;
        if (![original isEqual:[NSData dataWithContentsOfURL:input]]) return 9;
        puts("Export tests passed."); return 0;
    } @finally { [fm removeItemAtURL:root error:NULL]; }
}
