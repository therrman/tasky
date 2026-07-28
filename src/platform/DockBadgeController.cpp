#include "DockBadgeController.h"

#include "DockBadge.h"

DockBadgeController::DockBadgeController(QObject *parent)
    : QObject(parent)
{
}

void DockBadgeController::setCount(int count)
{
    if (m_count == count)
        return;
    m_count = count;
    platformSetDockBadge(count);
    emit countChanged();
}
