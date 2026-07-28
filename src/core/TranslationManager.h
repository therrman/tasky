#pragma once

#include <QObject>
#include <QString>

class QQmlApplicationEngine;
class QTranslator;

// Owns the app's active UI-language translator. Switching `language` swaps
// the installed QTranslator and asks the QML engine to retranslate, so
// qsTr()-based bindings update live without restarting the app.
class TranslationManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY languageChanged)

public:
    explicit TranslationManager(QQmlApplicationEngine *engine, QObject *parent = nullptr);

    QString language() const { return m_language; }
    void setLanguage(const QString &language);

    Q_INVOKABLE void resetToSystemDefault();

    // Reads help/help_<language>.md (falling back to English) from the
    // bundled Qt resources. Plain QFile I/O, not QML's XMLHttpRequest,
    // since Qt disables XHR's local/qrc file reads by default.
    Q_INVOKABLE QString helpText(const QString &language) const;

signals:
    void languageChanged();

private:
    static QString systemDefaultLanguage();

    QQmlApplicationEngine *m_engine = nullptr;
    QTranslator *m_translator = nullptr;
    QString m_language;
};
