#include "bluetoothagent.hpp"

#include <qdbusconnection.h>
#include <qdbuserror.h>
#include <qdbuspendingcall.h>
#include <qdbuspendingreply.h>
#include <qdbusservicewatcher.h>
#include <qloggingcategory.h>

namespace {

Q_LOGGING_CATEGORY(lcBluetoothAgent, "caelestia.services.bluetoothagent", QtInfoMsg)

} // namespace

namespace caelestia::shell::services {

using Qt::StringLiterals::operator""_s;

namespace {

const QString k_service = u"org.bluez"_s;
const QString k_managerPath = u"/org/bluez"_s;
const QString k_managerIface = u"org.bluez.AgentManager1"_s;
const QString k_agentPath = u"/org/caelestia/BluetoothAgent"_s;

QString addressFromPath(const QDBusObjectPath& device) {
    // e.g. /org/bluez/hci0/dev_AA_BB_CC_DD_EE_FF
    return device.path().section(u"/dev_"_s, -1).replace(u'_', u':');
}

QString formatPasskey(uint passkey) {
    return QString::number(passkey).rightJustified(6, u'0');
}

} // namespace

BluetoothAgent::BluetoothAgent(QObject* parent)
    : QObject(parent) {
    new BluetoothAgentAdaptor(this);

    auto bus = QDBusConnection::systemBus();
    if (!bus.isConnected() || !bus.registerObject(k_agentPath, this, QDBusConnection::ExportAdaptors)) {
        qCWarning(lcBluetoothAgent) << "Failed to export agent:" << bus.lastError().message();
        return;
    }

    auto* watcher = new QDBusServiceWatcher(k_service, bus, QDBusServiceWatcher::WatchForOwnerChange, this);
    QObject::connect(watcher, &QDBusServiceWatcher::serviceOwnerChanged, this,
        [this](const QString&, const QString&, const QString& newOwner) {
            released();
            if (!newOwner.isEmpty())
                registerAgent();
        });

    registerAgent();
}

BluetoothAgent::~BluetoothAgent() {
    reject();

    auto bus = QDBusConnection::systemBus();
    if (m_registered) {
        auto msg = QDBusMessage::createMethodCall(k_service, k_managerPath, k_managerIface, u"UnregisterAgent"_s);
        msg << QVariant::fromValue(QDBusObjectPath(k_agentPath));
        bus.send(msg);
    }
    bus.unregisterObject(k_agentPath);
}

bool BluetoothAgent::registered() const {
    return m_registered;
}

BluetoothAgent::Request BluetoothAgent::request() const {
    return m_request;
}

QString BluetoothAgent::address() const {
    return m_address;
}

QString BluetoothAgent::code() const {
    return m_code;
}

void BluetoothAgent::registerAgent() {
    auto msg = QDBusMessage::createMethodCall(k_service, k_managerPath, k_managerIface, u"RegisterAgent"_s);
    msg << QVariant::fromValue(QDBusObjectPath(k_agentPath)) << u"KeyboardDisplay"_s;
    // Don't start BlueZ just for this, the watcher registers the agent once it is running
    msg.setAutoStartService(false);

    auto* call = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg), this);
    QObject::connect(call, &QDBusPendingCallWatcher::finished, this, [this](QDBusPendingCallWatcher* watcher) {
        watcher->deleteLater();
        const QDBusPendingReply<> reply = *watcher;
        if (reply.isError()) {
            qCInfo(lcBluetoothAgent) << "Agent not registered:" << reply.error().message();
            return;
        }
        setRegistered(true);

        // Also handle pairing started by other devices
        auto defaultMsg =
            QDBusMessage::createMethodCall(k_service, k_managerPath, k_managerIface, u"RequestDefaultAgent"_s);
        defaultMsg << QVariant::fromValue(QDBusObjectPath(k_agentPath));
        QDBusConnection::systemBus().send(defaultMsg);
    });
}

void BluetoothAgent::setRegistered(bool registered) {
    if (m_registered == registered)
        return;
    m_registered = registered;
    emit registeredChanged();
}

void BluetoothAgent::setRequest(Request request, const QString& address, const QString& code) {
    if (m_request == request && m_address == address && m_code == code)
        return;
    m_request = request;
    m_address = address;
    m_code = code;
    emit requestChanged();
}

void BluetoothAgent::replyRejected(const QDBusMessage& message) {
    if (message.type() == QDBusMessage::MethodCallMessage)
        QDBusConnection::systemBus().send(message.createErrorReply(u"org.bluez.Error.Rejected"_s, u"Rejected"_s));
}

void BluetoothAgent::ask(
    Request request, const QDBusObjectPath& device, const QString& code, const QDBusMessage& message) {
    message.setDelayedReply(true);
    replyRejected(m_message); // Only one question at a time
    m_message = message;
    setRequest(request, addressFromPath(device), code);
}

void BluetoothAgent::show(const QDBusObjectPath& device, const QString& code) {
    replyRejected(m_message);
    m_message = {};
    setRequest(Request::ShowCode, addressFromPath(device), code);
}

void BluetoothAgent::accept(const QString& code) {
    if (m_message.type() != QDBusMessage::MethodCallMessage)
        return;

    QDBusMessage reply;
    if (m_request == Request::EnterPin) {
        if (code.isEmpty() || code.size() > 16) // Limits set by BlueZ
            return;
        reply = m_message.createReply(code);
    } else if (m_request == Request::EnterCode) {
        bool ok = false;
        const auto passkey = code.toUInt(&ok);
        if (!ok || passkey > 999999)
            return;
        reply = m_message.createReply(QVariant::fromValue(passkey));
    } else {
        reply = m_message.createReply();
    }

    QDBusConnection::systemBus().send(reply);
    m_message = {};
    setRequest(Request::None);
}

void BluetoothAgent::reject() {
    replyRejected(m_message);
    m_message = {};
    setRequest(Request::None);
}

void BluetoothAgent::authorizeService(const QDBusObjectPath& device, const QDBusMessage& message) {
    message.setDelayedReply(true);

    // Paired devices may use their services, anything else may not
    auto msg = QDBusMessage::createMethodCall(k_service, device.path(), u"org.freedesktop.DBus.Properties"_s, u"Get"_s);
    msg << u"org.bluez.Device1"_s << u"Paired"_s;

    auto* call = new QDBusPendingCallWatcher(QDBusConnection::systemBus().asyncCall(msg), this);
    QObject::connect(call, &QDBusPendingCallWatcher::finished, this, [this, message](QDBusPendingCallWatcher* watcher) {
        watcher->deleteLater();
        const QDBusPendingReply<QDBusVariant> reply = *watcher;
        if (!reply.isError() && reply.value().variant().toBool())
            QDBusConnection::systemBus().send(message.createReply());
        else
            replyRejected(message);
    });
}

void BluetoothAgent::cancel() {
    // BlueZ has given up on the question, so it doesn't expect a reply
    m_message = {};
    setRequest(Request::None);
}

void BluetoothAgent::released() {
    cancel();
    setRegistered(false);
}

BluetoothAgentAdaptor::BluetoothAgentAdaptor(BluetoothAgent* agent)
    : QDBusAbstractAdaptor(agent)
    , m_agent(agent) {}

void BluetoothAgentAdaptor::Release() {
    m_agent->released();
}

QString BluetoothAgentAdaptor::RequestPinCode(const QDBusObjectPath& device, const QDBusMessage& message) {
    m_agent->ask(BluetoothAgent::Request::EnterPin, device, {}, message);
    return {};
}

void BluetoothAgentAdaptor::DisplayPinCode(const QDBusObjectPath& device, const QString& pincode) {
    m_agent->show(device, pincode);
}

uint BluetoothAgentAdaptor::RequestPasskey(const QDBusObjectPath& device, const QDBusMessage& message) {
    m_agent->ask(BluetoothAgent::Request::EnterCode, device, {}, message);
    return 0;
}

void BluetoothAgentAdaptor::DisplayPasskey(const QDBusObjectPath& device, uint passkey, ushort entered) {
    Q_UNUSED(entered)
    m_agent->show(device, formatPasskey(passkey));
}

void BluetoothAgentAdaptor::RequestConfirmation(
    const QDBusObjectPath& device, uint passkey, const QDBusMessage& message) {
    m_agent->ask(BluetoothAgent::Request::Confirm, device, formatPasskey(passkey), message);
}

void BluetoothAgentAdaptor::RequestAuthorization(const QDBusObjectPath& device, const QDBusMessage& message) {
    m_agent->ask(BluetoothAgent::Request::Authorize, device, {}, message);
}

void BluetoothAgentAdaptor::AuthorizeService(
    const QDBusObjectPath& device, const QString& uuid, const QDBusMessage& message) {
    Q_UNUSED(uuid)
    m_agent->authorizeService(device, message);
}

void BluetoothAgentAdaptor::Cancel() {
    m_agent->cancel();
}

} // namespace caelestia::shell::services
