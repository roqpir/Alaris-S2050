// A local, printable quick-start page for the initial PDF preview.
@interface ExamplePage : NSView
@end
@implementation ExamplePage
- (BOOL)isFlipped { return YES; }
- (void)drawRect:(NSRect)dirty {
    (void)dirty;
    NSColor *ink=[NSColor colorWithSRGBRed:0.07 green:0.16 blue:0.25 alpha:1];
    NSColor *teal=[NSColor colorWithSRGBRed:0.01 green:0.44 blue:0.42 alpha:1];
    [NSColor.whiteColor setFill]; NSRectFill(self.bounds);
    [ink setFill]; NSRectFill(NSMakeRect(0,0,595,236));
    [teal setFill]; NSRectFill(NSMakeRect(0,236,595,10));
    void (^print)(NSString *,CGFloat,CGFloat,CGFloat,NSFontWeight,NSColor *)=
        ^(NSString *text,CGFloat x,CGFloat y,CGFloat size,NSFontWeight weight,NSColor *color) {
        [text drawAtPoint:NSMakePoint(x,y) withAttributes:@{NSFontAttributeName:[NSFont systemFontOfSize:size weight:weight],NSForegroundColorAttributeName:color}];
    };
    print(@"S2050   /   KURZANLEITUNG",48,41,20,NSFontWeightBold,NSColor.whiteColor);
    print(@"Vom Papier\nzum PDF.",46,85,54,NSFontWeightBold,NSColor.whiteColor);
    NSArray *rows=@[@[@"Scanner verbinden",@"USB anschließen, A4 einlegen."],
                    @[@"Profil wählen",@"Für Briefe eignet sich „Dokument“."],
                    @[@"Scan starten",@"Dateiname und Zielordner wählen."]];
    for (NSInteger i=0;i<3;i++) {
        CGFloat y=302+i*141;
        print([NSString stringWithFormat:@"0%ld",(long)i+1],48,y,26,NSFontWeightBold,teal);
        print(rows[i][0],115,y,28,NSFontWeightSemibold,ink);
        print(rows[i][1],115,y+44,23,NSFontWeightRegular,ink);
    }
    [teal setFill]; NSRectFill(NSMakeRect(48,738,499,2));
    print(@"A4   /   VORDERSEITE   /   BIS ZU 100 SEITEN",48,768,19,NSFontWeightBold,teal);
}
@end
