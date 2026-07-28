#include "DockBadge.h"

#import <Cocoa/Cocoa.h>

void platformSetDockBadge(int count)
{
    NSDockTile *tile = [NSApp dockTile];
    if (count > 0) {
        tile.badgeLabel = [NSString stringWithFormat:@"%ld", (long)count];
    } else {
        tile.badgeLabel = nil;
    }
}
