#pragma once

#include <qdbusabstractadaptor.h>
#include <qdbusextratypes.h>
#include <qdbusmessage.h>
#include <qobject.h>
#include <qqmlintegration.h>
#include <qstring.h>

namespace caelestia::shell::services {

// Answers pairing questions from BlueZ. Without an agent, any pairing that needs a code or a confirmation fails.
class BluetoothAgent : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool registered READ registered NOTIFY registeredChanged)
    Q_PROPERTY(Request request READ request NOTIFY requestChanged)
    Q_PROPERTY(QString address READ address NOTIFY requestChanged)
    Q_PROPERTY(QString code READ code NOTIFY requestChanged)

public:
    enum class Request : quint8 {
        None,
        Confirm,   // Check that both devices show the same code
        Authorize, // Allow a device to pair without a code
        EnterPin,  // Enter the device's PIN
        EnterCode, // Enter the number shown by the device
        ShowCode,  // Show the code to type on the device
    };
    Q_ENUM(Request)

    explicit BluetoothAgent(QObject* parent = nullptr);
    ~BluetoothAgent() override;

    [[nodiscard]] bool registered() const;
    [[nodiscard]] Request request() const;
    [[nodiscard]] QString address() const;
    [[nodiscard]] QString code() const;

    Q_INVOKABLE void accept(const QString& code = {});
    Q_INVOKABLE void reject();

    // Called by the D-Bus adaptor
    void ask(Request request, const QDBusObjectPath& device, const QString& code, const QDBusMessage& message);
    void show(const QDBusObjectPath& device, const QString& code);
    void authorizeService(const QDBusObjectPath& device, const QDBusMessage& message);
    void cancel();
    void released();

signals:
    void registeredChanged();
    void requestChanged();

private:
    void registerAgent();
    void setRegistered(bool registered);
    void setRequest(Request request, const QString& address = {}, const QString& code = {});
    void replyRejected(const QDBusMessage& message);

    bool m_registered = false;
    Request m_request = Request::None;
    QString m_address;
    QString m_code;
    QDBusMessage m_message;
};

class BluetoothAgentAdaptor : public QDBusAbstractAdaptor {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.bluez.Agent1")

public:
    explicit BluetoothAgentAdaptor(BluetoothAgent* agent);

public slots:
    // NOLINTBEGIN(readability-identifier-naming) Names are defined by BlueZ
    void Release();
    QString RequestPinCode(const QDBusObjectPath& device, const QDBusMessage& message);
    void DisplayPinCode(const QDBusObjectPath& device, const QString& pincode);
    uint RequestPasskey(const QDBusObjectPath& device, const QDBusMessage& message);
    void DisplayPasskey(const QDBusObjectPath& device, uint passkey, ushort entered);
    void RequestConfirmation(const QDBusObjectPath& device, uint passkey, const QDBusMessage& message);
    void RequestAuthorization(const QDBusObjectPath& device, const QDBusMessage& message);
    void AuthorizeService(const QDBusObjectPath& device, const QString& uuid, const QDBusMessage& message);
    void Cancel();
    // NOLINTEND(readability-identifier-naming)

private:
    BluetoothAgent* m_agent;
};

} // namespace caelestia::shell::services
