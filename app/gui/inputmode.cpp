#include "inputmode.h"

#include <QCoreApplication>
#include <QGuiApplication>
#include <QInputMethodQueryEvent>
#include <QKeyEvent>
#include <QWindow>

InputMode* InputMode::instance()
{
    static InputMode* s_Instance = new InputMode(qApp);
    return s_Instance;
}

InputMode::InputMode(QObject* parent)
    : QObject(parent)
{
}

void InputMode::setState(bool keyboard, const QString& family)
{
    if (keyboard == m_Keyboard && family == m_GamepadFamily) {
        return;
    }
    m_Keyboard = keyboard;
    m_GamepadFamily = family;
    emit changed();
}

void InputMode::noteGamepad(SDL_GameController* controller)
{
    QString family = m_GamepadFamily;

#if SDL_VERSION_ATLEAST(2, 0, 12)
    if (controller != nullptr) {
        switch (SDL_GameControllerGetType(controller)) {
        case SDL_CONTROLLER_TYPE_XBOX360:
        case SDL_CONTROLLER_TYPE_XBOXONE:
            family = QStringLiteral("xbox");
            break;
        case SDL_CONTROLLER_TYPE_PS3:
        case SDL_CONTROLLER_TYPE_PS4:
#if SDL_VERSION_ATLEAST(2, 0, 14)
        case SDL_CONTROLLER_TYPE_PS5:
#endif
            family = QStringLiteral("playstation");
            break;
        case SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_PRO:
#if SDL_VERSION_ATLEAST(2, 24, 0)
        case SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_LEFT:
        case SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT:
        case SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_PAIR:
#endif
            family = QStringLiteral("nintendo");
            break;
        default:
            family = QStringLiteral("generic");
            break;
        }
    }
#else
    Q_UNUSED(controller);
#endif

    setState(false, family);
}

static bool focusAcceptsText()
{
    QObject* focus = QGuiApplication::focusObject();
    if (focus == nullptr) {
        return false;
    }
    QInputMethodQueryEvent query(Qt::ImEnabled);
    QCoreApplication::sendEvent(focus, &query);
    return query.value(Qt::ImEnabled).toBool();
}

bool InputMode::eventFilter(QObject* watched, QEvent* event)
{
    if ((event->type() != QEvent::KeyPress && event->type() != QEvent::KeyRelease) ||
            !event->spontaneous() || qobject_cast<QWindow*>(watched) == nullptr) {
        return false;
    }

    auto keyEvent = static_cast<QKeyEvent*>(event);
    if (event->type() == QEvent::KeyPress) {
        setState(true, m_GamepadFamily);
    }

    if (keyEvent->modifiers() & (Qt::ControlModifier | Qt::AltModifier | Qt::MetaModifier)) {
        return false;
    }

    Qt::Key mapped;
    switch (keyEvent->key()) {
    case Qt::Key_X: mapped = Qt::Key_Menu; break;
    case Qt::Key_Y: mapped = Qt::Key_Yellow; break;
    case Qt::Key_S: mapped = Qt::Key_Hangup; break;
    case Qt::Key_Q: mapped = Qt::Key_MediaPrevious; break;
    case Qt::Key_E: mapped = Qt::Key_MediaNext; break;
    default: return false;
    }

    if (focusAcceptsText()) {
        return false;
    }

    QKeyEvent remapped(keyEvent->type(), mapped, keyEvent->modifiers(),
                       QString(), keyEvent->isAutoRepeat(), keyEvent->count());
    QCoreApplication::sendEvent(watched, &remapped);
    return true;
}
