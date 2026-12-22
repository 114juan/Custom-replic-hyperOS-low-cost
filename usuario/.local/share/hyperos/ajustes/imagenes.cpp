#include "imagenes.h"
#include "nucleo.h"
#include <QCryptographicHash>
#include <QDir>
#include <QDirIterator>
#include <QFileInfo>
#include <QHash>
#include <QImageReader>
#include <QPainter>
#include <QSaveFile>
#include <QStandardPaths>
#include <QThread>
#include <QUrl>
#include <atomic>
#include <memory>
#include <mutex>
class Respuesta : public QQuickImageResponse {
public:
    std::shared_ptr<std::atomic<bool>> para = std::make_shared<std::atomic<bool>>(false); QImage i;
    QString errorString() const override { return i.isNull() ? QStringLiteral("sin imagen") : QString(); }
    QQuickTextureFactory *textureFactory() const override { return QQuickTextureFactory::textureFactoryForImage(i); } void cancel() override { *para = true; }
};
// ---- iconos: un indice nombre -> archivo del tema propio, hicolor y pixmaps
static int nota(const QString &r) { if (r.contains("/scalable/")) return 90; if (r.contains("symbolic")) return 1; static const QHash<QString, int> t{{"48", 60}, {"64", 95}, {"72", 88}, {"96", 98}, {"128", 100}, {"256", 85}, {"192", 86}, {"512", 50}, {"32", 40}, {"24", 20}, {"22", 19}, {"16", 10}}; for (const QString &p : r.split('/')) { const QString n = p.section('x', 0, 0); if (t.contains(n)) return t[n]; } return 30; }
static QString archivoDe(const QString &n) {
    static std::once_flag f; static QHash<QString, QPair<int, QString>> h;
    std::call_once(f, [] { const QString d = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + "/icons"; int peso = 3000; for (const QString &raiz : {d + "/HyperOS", d + "/hicolor", QString("/usr/share/icons/hicolor"), QString("/usr/share/pixmaps")}) { QDirIterator i(raiz, {"*.png", "*.svg", "*.xpm"}, QDir::Files, QDirIterator::Subdirectories | QDirIterator::FollowSymlinks); while (i.hasNext()) { const QString r = i.next(); if (r.contains("/mimetypes/") || r.contains("/actions/") || r.contains("/status/")) continue; const QString b = i.fileInfo().completeBaseName(); const int v = peso + nota(r.mid(raiz.size())); auto it = h.find(b); if (it == h.end() || it->first < v) h[b] = {v, r}; } peso -= 1000; } });
    if (n.startsWith('/')) return QFile::exists(n) ? n : QString(); QString k = n; if (k.endsWith(".png") || k.endsWith(".svg") || k.endsWith(".xpm")) k.chop(4); return h.value(k).second;
}
static QImage carga(const QString &f, const QSize &s) { QImageReader l(f); l.setDecideFormatFromContent(true); const QSize o = l.size(); if (o.isValid() && qint64(o.width()) * o.height() > 200000000) return {}; if (o.isValid() && s.isValid()) l.setScaledSize(o.scaled(s, Qt::KeepAspectRatioByExpanding)); return l.read(); }
Iconos::Iconos() { pozo.setMaxThreadCount(1); pozo.setExpiryTimeout(4000); } Iconos::~Iconos() { pozo.waitForDone(); }
QQuickImageResponse *Iconos::requestImageResponse(const QString &id, const QSize &p) {
    auto *q = new Respuesta; auto para = q->para; const int L = qMax(16, p.width()); pozo.start([=] { if (!*para) { const QString n = QUrl::fromPercentEncoding(id.toUtf8()), f = archivoDe(n); if (!f.isEmpty()) { QImage i = carga(f, {L, L}); if (!i.isNull() && i.size() != QSize(L, L)) i = i.scaled(L, L, Qt::KeepAspectRatio, Qt::SmoothTransformation); if (!i.isNull()) q->i = i.convertToFormat(QImage::Format_ARGB32_Premultiplied); }
            if (q->i.isNull()) { QImage o(L, L, QImage::Format_ARGB32_Premultiplied); o.fill(Qt::transparent); QPainter g(&o); g.setRenderHint(QPainter::Antialiasing); g.setPen(Qt::NoPen); g.setBrush(QColor("#5b6b80")); g.drawRoundedRect(QRectF(0, 0, L, L), L * .24, L * .24); g.setBrush(QColor(255, 255, 255, 220)); const qreal a = L * .16, m = L * .5; for (int x = 0; x < 2; x++) for (int y = 0; y < 2; y++) g.drawRoundedRect(QRectF(m - a * 1.15 + x * a * 1.3, m - a * 1.15 + y * a * 1.3, a, a), a * .25, a * .25); g.end(); q->i = o; } } Q_EMIT q->finished(); }); return q;
}
// ---- fondos: recorte redondeado ya hecho, guardado en ~/.cache/hyper-ajustes/fondos
Miniaturas::Miniaturas() { pozo.setMaxThreadCount(1); pozo.setThreadPriority(QThread::LowPriority); pozo.setExpiryTimeout(4000); } Miniaturas::~Miniaturas() { pozo.waitForDone(); }
QQuickImageResponse *Miniaturas::requestImageResponse(const QString &id, const QSize &p) {
    auto *q = new Respuesta; auto para = q->para; const QSize s(qMax(32, p.width()), qMax(32, p.height())); pozo.start([=] { if (!*para) { const QString r = QUrl::fromPercentEncoding(id.toUtf8()); const QFileInfo fi(r); const QString dir = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + "/hyper-ajustes/fondos", f = dir + "/" + QCryptographicHash::hash((r + "|" + QString::number(fi.lastModified().toSecsSinceEpoch()) + "|" + QString::number(s.width()) + "x" + QString::number(s.height())).toUtf8(), QCryptographicHash::Md5).toHex() + ".png"; QImage i(f);
            if (i.isNull() && !*para) { QImage c = carga(r, s); if (!c.isNull()) { c = c.copy((c.width() - s.width()) / 2, (c.height() - s.height()) / 2, s.width(), s.height()); QImage o(s, QImage::Format_ARGB32_Premultiplied); o.fill(Qt::transparent); QPainter g(&o); g.setRenderHint(QPainter::Antialiasing); g.setPen(Qt::NoPen); g.setBrush(QBrush(c.convertToFormat(QImage::Format_ARGB32_Premultiplied))); g.drawRoundedRect(QRectF(QPointF(0, 0), QSizeF(s)), 12, 12); g.end(); i = o; QDir().mkpath(dir); QSaveFile a(f); if (a.open(QIODevice::WriteOnly) && i.save(&a, "PNG", 70)) a.commit(); } } q->i = i.isNull() ? i : i.convertToFormat(QImage::Format_ARGB32_Premultiplied); } Q_EMIT q->finished(); }); return q;
}
