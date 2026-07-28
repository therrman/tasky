#pragma once

// Platform-specific Dock/taskbar badge. Implemented natively per platform
// (see DockBadge.mm for macOS); DockBadge_stub.cpp is a no-op for platforms
// that don't have an implementation yet.
void platformSetDockBadge(int count);
