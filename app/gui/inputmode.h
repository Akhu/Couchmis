#pragma once

#include <QObject>
#include <QString>

#include "SDL_compat.h"

// Tracks which input device the user touched last, so the UI can show matching
// button glyphs: keycaps after a real key press, the right controller family
// (Xbox / PlayStation / Nintendo / neutral) after a gamepad button.
//
// Gamepad buttons reach QML as synthetic key events sent by SdlGamepadKeyNavigation
// (non-spontaneous), so a spontaneous key event on a window is a real keyboard.
//
// It also gives the keyboard the controller actions that have no key of their own:
// X -> Key_Menu (options), Y -> Key_Yellow, S -> Key_Hangup (settings),
// Q / E -> Key_MediaPrevious / Key_MediaNext (previous / next category).
// Never while a text field has focus, and never with Ctrl, Alt or Meta held.
class InputMode : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool keyboard READ keyboard NOTIFY changed)
    Q_PROPERTY(QString gamepadFamily READ gamepadFamily NOTIFY changed)

public:
    static InputMode* instance();

    bool keyboard() const { return m_Keyboard; }
    QString gamepadFamily() const { return m_GamepadFamily; }

    void noteGamepad(SDL_GameController* controller);

signals:
    void changed();

protected:
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    explicit InputMode(QObject* parent = nullptr);

    void setState(bool keyboard, const QString& family);

    bool m_Keyboard = false;
    QString m_GamepadFamily = QStringLiteral("xbox");
};
