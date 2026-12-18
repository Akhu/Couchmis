// Keep the pinned upstream tree intact. The sequence number is already host-endian.
// Observe only packets received from the socket, never reconstructed FEC entries.
#define RtpvAddPacket deckQueuePacket
#include "moonlight-common-c/src/RtpVideoQueue.c"
#undef RtpvAddPacket

extern void deckObserveSequence(uint16_t sequence);
int RtpvAddPacket(PRTP_VIDEO_QUEUE q, PRTP_PACKET p, int len, PRTPV_QUEUE_ENTRY entry)
{
    deckObserveSequence(p->sequenceNumber);
    return deckQueuePacket(q, p, len, entry);
}
