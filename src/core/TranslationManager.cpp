#include "TranslationManager.h"

#include <QCoreApplication>
#include <QFile>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QTranslator>

namespace {
const QStringList kSupportedLanguages = {"cs", "sk", "de", "es"};
}

TranslationManager::TranslationManager(QQmlApplicationEngine *engine, QObject *parent)
    : QObject(parent)
    , m_engine(engine)
{
    setLanguage(systemDefaultLanguage());
}

QString TranslationManager::systemDefaultLanguage()
{
    const QString systemLanguage = QLocale::system().name().left(2);
    return kSupportedLanguages.contains(systemLanguage) ? systemLanguage : QStringLiteral("en");
}

void TranslationManager::resetToSystemDefault()
{
    setLanguage(systemDefaultLanguage());
}

QString TranslationManager::helpText(const QString &language) const
{
    static const QStringList supportedHelpLanguages = {"cs", "en", "de", "es", "sk"};
    const QString code = supportedHelpLanguages.contains(language) ? language : QStringLiteral("en");

    QFile file(QStringLiteral(":/qt/qml/Tasky/help/help_%1.md").arg(code));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return QString();
    return QString::fromUtf8(file.readAll());
}

void TranslationManager::setLanguage(const QString &language)
{
    if (m_translator) {
        QCoreApplication::removeTranslator(m_translator);
        delete m_translator;
        m_translator = nullptr;
    }

    if (language != QStringLiteral("en")) {
        auto *translator = new QTranslator(this);
        if (translator->load(QStringLiteral(":/i18n/tasky_%1.qm").arg(language))) {
            QCoreApplication::installTranslator(translator);
            m_translator = translator;
        } else {
            delete translator;
        }
    }

    m_language = language;
    if (m_engine)
        m_engine->retranslate();
    emit languageChanged();
}
