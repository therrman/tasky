#pragma once

#include <QObject>

// Exposes the platform Dock/taskbar badge (see DockBadge.h) as a QML-bindable
// property, so the current view can just bind a count to it.
class DockBadgeController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int count READ count WRITE setCount NOTIFY countChanged)

public:
    explicit DockBadgeController(QObject *parent = nullptr);

    int count() const { return m_count; }
    void setCount(int count);

signals:
    void countChanged();

private:
    int m_count = 0;
};
