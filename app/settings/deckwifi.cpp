#include "deckmetrics.h"
#ifdef Q_OS_LINUX
#include <QDir>
#include <QFile>
#include <QHash>
#include <linux/genetlink.h>
#include <linux/nl80211.h>
#include <sys/socket.h>
#include <unistd.h>
#include <cstring>

namespace {
// Local driver statistics for an associated station only. No scan or identifiers in logs.
using Attributes = QHash<int,QByteArray>;
Attributes decode(const QByteArray& data) {
    Attributes fields;
    for (int i = 0; i + NLA_HDRLEN <= data.size();) {
        nlattr a{};
        memcpy(&a,data.constData()+i,sizeof(a));
        if (a.nla_len < NLA_HDRLEN || a.nla_len > data.size()-i) break;
        fields.insert(a.nla_type & NLA_TYPE_MASK, data.mid(i+NLA_HDRLEN,a.nla_len-NLA_HDRLEN));
        i += NLA_ALIGN(a.nla_len);
    }
    return fields;
}
template<class T> T number(QByteArray bytes) {
    T result{};
    if (bytes.size() == sizeof(T)) memcpy(&result,bytes.constData(),sizeof(T));
    return result;
}
struct Query {
    int fd = socket(AF_NETLINK,SOCK_RAW | SOCK_CLOEXEC,NETLINK_GENERIC);
    ~Query(){ if (fd >= 0) close(fd); }
    Attributes ask(quint16 family, quint8 command, quint16 key, const QByteArray& value, bool dump=false) {
        if (fd < 0) return {};
        timeval limit{0,50000};
        if (setsockopt(fd,SOL_SOCKET,SO_RCVTIMEO,&limit,sizeof(limit))<0) return {};
        struct {
            nlmsghdr header;
            genlmsghdr gen;
            nlattr attr;
            char bytes[16];
        } packet{};
        if (value.size()>16) return {};
        packet.header.nlmsg_type = family;
        packet.header.nlmsg_len = NLMSG_HDRLEN + GENL_HDRLEN + NLA_ALIGN(NLA_HDRLEN+value.size());
        packet.header.nlmsg_flags = NLM_F_REQUEST | (dump ? NLM_F_DUMP : 0);
        packet.header.nlmsg_seq = command;
        packet.gen.cmd = command;
        packet.gen.version = 1;
        packet.attr.nla_type = key;
        packet.attr.nla_len = NLA_HDRLEN + value.size();
        memcpy(packet.bytes,value.constData(),value.size());
        sockaddr_nl kernel{};
        kernel.nl_family=AF_NETLINK;
        if (sendto(fd,&packet,packet.header.nlmsg_len,0,(sockaddr*)&kernel,sizeof(kernel))<0) return {};
        alignas(nlmsghdr) char reply[32768];
        sockaddr_nl sender{};
        socklen_t len=sizeof(sender);
        int n=recvfrom(fd,reply,sizeof(reply),0,(sockaddr*)&sender,&len);
        const auto* h=reinterpret_cast<const nlmsghdr*>(reply);
        if (sender.nl_pid || n < NLMSG_HDRLEN+GENL_HDRLEN || !NLMSG_OK(h,n) ||
            h->nlmsg_type!=family || h->nlmsg_seq!=command || h->nlmsg_len < NLMSG_HDRLEN+GENL_HDRLEN) return {};
        return decode(QByteArray(reply+NLMSG_HDRLEN+GENL_HDRLEN,h->nlmsg_len-NLMSG_HDRLEN-GENL_HDRLEN));
    }
};
}
#endif

QVariantMap Deck::wifiLink() {
    QVariantMap out;
#ifdef Q_OS_LINUX
    QDir net("/sys/class/net");
    for (const auto& dev : net.entryList(QDir::Dirs|QDir::NoDotAndDotDot)) {
        if (!QFile::exists(net.filePath(dev+"/phy80211"))) continue;
        QFile file(net.filePath(dev+"/ifindex"));
        if (!file.open(QIODevice::ReadOnly)) continue;
        quint32 index=file.readAll().trimmed().toUInt();
        if (!index) continue;
        Query query;
        const auto id=number<quint16>(query.ask(GENL_ID_CTRL,CTRL_CMD_GETFAMILY,
                                    CTRL_ATTR_FAMILY_NAME,QByteArray("nl80211",8)).value(CTRL_ATTR_FAMILY_ID));
        if (!id) continue;
        QByteArray arg(reinterpret_cast<const char*>(&index),sizeof(index));
        auto iface=query.ask(id,NL80211_CMD_GET_INTERFACE,NL80211_ATTR_IFINDEX,arg);
        if (number<quint32>(iface.value(NL80211_ATTR_IFTYPE))!=NL80211_IFTYPE_STATION) continue;
        const int freq=number<quint32>(iface.value(NL80211_ATTR_WIPHY_FREQ));
        if (!freq) continue;
        auto station=decode(query.ask(id,NL80211_CMD_GET_STATION,NL80211_ATTR_IFINDEX,arg,true)
                            .value(NL80211_ATTR_STA_INFO));
        out["frequency_mhz"]=freq;
        if (freq>=2412 && freq<=2484) {
            out["band"]="2.4 GHz";
            out["channel"]=freq==2484 ? 14 : (freq-2407)/5;
        } else if (freq>=5000 && freq<5925) {
            out["band"]="5 GHz";
            out["channel"]=(freq-5000)/5;
        } else if (freq>=5935 && freq<=7115) {
            out["band"]="6 GHz";
            out["channel"]=freq==5935 ? 2 : (freq-5950)/5;
        }
        // Cumulative station counters, including other traffic on this Wi-Fi link.
        if (station.contains(NL80211_STA_INFO_TX_RETRIES))
            out["station_tx_retries"] = number<quint32>(station.value(NL80211_STA_INFO_TX_RETRIES));
        if (station.contains(NL80211_STA_INFO_TX_FAILED))
            out["station_tx_failed"] = number<quint32>(station.value(NL80211_STA_INFO_TX_FAILED));
        if (station.contains(NL80211_STA_INFO_SIGNAL))
            out["signal_dbm"]=int(number<qint8>(station.value(NL80211_STA_INFO_SIGNAL)));
        for (auto k : {NL80211_STA_INFO_TX_BITRATE, NL80211_STA_INFO_RX_BITRATE}) {
            auto rate=decode(station.value(k));
            if (rate.isEmpty()) continue;
            const auto speed=rate.contains(NL80211_RATE_INFO_BITRATE32) ?
                number<quint32>(rate.value(NL80211_RATE_INFO_BITRATE32)) :
                number<quint16>(rate.value(NL80211_RATE_INFO_BITRATE));
            if (speed) out[k==NL80211_STA_INFO_RX_BITRATE?"rx_mbps":"tx_mbps"]=speed/10.0;
            if (rate.contains(NL80211_RATE_INFO_EHT_MCS)) out["wifi"]="Wi-Fi 7";
            else if (rate.contains(NL80211_RATE_INFO_HE_MCS)) out["wifi"]=freq>=5935?"Wi-Fi 6E":"Wi-Fi 6";
            else if (rate.contains(NL80211_RATE_INFO_VHT_MCS)) out["wifi"]="Wi-Fi 5";
            else if (rate.contains(NL80211_RATE_INFO_MCS)) out["wifi"]="Wi-Fi 4";
        }
        break;
    }
#endif
    return out;
}
