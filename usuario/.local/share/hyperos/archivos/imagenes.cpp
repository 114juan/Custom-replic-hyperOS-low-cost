#include "imagenes.h"
#include "entrada.h"
#include <QCryptographicHash>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QPointer>
#include <QProcess>
#include <QRandomGenerator>
#include <QStandardPaths>
#include <QThread>
#include <QUrl>
#include <atomic>
#include <memory>
#include <mutex>

static void glifo(QPainter &p, const QRectF &r, const QString &n, qreal tam, const QColor &c) { QFont f("Material Symbols Rounded"); f.setPixelSize(int(tam)); f.setVariableAxis("FILL", 1); f.setVariableAxis("wght", 500); f.setHintingPreference(QFont::PreferNoHinting); p.setFont(f); p.setPen(c); p.drawText(r, Qt::AlignCenter, n); }
static void cremallera(QPainter &p, qreal x, qreal y, qreal u) { p.setPen(Qt::NoPen); p.setBrush(Qt::white); for (int i = 0; i < 4; i++) p.drawRect(QRectF(x + (i % 2 ? 0 : -u), y + i * u, u, u)); QPainterPath q; q.addRoundedRect(QRectF(x - u, y + 4.6 * u, 2 * u, 2.6 * u), u * .4, u * .4); q.addRect(QRectF(x - u * .4, y + 5.9 * u, u * .8, u * .7)); q.setFillRule(Qt::OddEvenFill); p.drawPath(q); }
static void carpeta(QPainter &p, qreal L, const QString &g) {
    const qreal u = L / 36, x = 0, y = 3 * u, w = 36 * u, h = 30 * u; p.setPen(Qt::NoPen); QPainterPath a; a.addRoundedRect(QRectF(x, y, 16 * u, 12 * u), 3.4 * u, 3.4 * u); a.addRoundedRect(QRectF(x, y + 3 * u, w, 20 * u), 3.4 * u, 3.4 * u); a.setFillRule(Qt::WindingFill); p.setBrush(QColor("#ffb215")); p.drawPath(a);
    p.setBrush(QColor("#fff1c4")); p.drawRoundedRect(QRectF(x + 2.2 * u, y + 5.2 * u, w - 4.4 * u, 8 * u), 1.4 * u, 1.4 * u); QLinearGradient d(0, y + 7 * u, 0, y + h); d.setColorAt(0, QColor("#ffd22b")); d.setColorAt(1, QColor("#ffb92c")); p.setBrush(d); p.drawRoundedRect(QRectF(x, y + 7 * u, w, h - 7 * u), 3.4 * u, 3.4 * u);
    if (!g.isEmpty()) glifo(p, QRectF(x, y + 7.4 * u, w, h - 7 * u), g, 15 * u, QColor("#b9790a"));
}
static void hoja(QPainter &p, qreal L, const QString &t, const QString &e) {
    static const QHash<QString, QPair<QString, QString>> m{{"img", {"#7561ff", "image"}}, {"vid", {"#7561ff", "videocam"}}, {"aud", {"#fa382e", "music_note"}}, {"zip", {"#3480ff", ""}}, {"pdf", {"#fa382d", "PDF"}}, {"doc", {"#3480ff", "W"}}, {"xls", {"#1fae54", "X"}}, {"ppt", {"#ff7a2b", "P"}}, {"txt", {"#8b9caf", "TXT"}}, {"cod", {"#5b6b80", "code"}}, {"eje", {"#8b9caf", ""}}, {"fue", {"#8b9caf", "Aa"}}, {"iso", {"#8b9caf", "ISO"}}, {"otr", {"#8b9caf", ""}}};
    const auto k = m.value(t, m["otr"]); const QColor c(k.first); const qreal u = L / 36, x = 3.6 * u, w = 28.8 * u, h = 36 * u, r = 4 * u, s = 9 * u; QPainterPath a; a.moveTo(x + r, 0); a.lineTo(x + w - s, 0); a.lineTo(x + w, s); a.lineTo(x + w, h - r); a.quadTo(x + w, h, x + w - r, h); a.lineTo(x + r, h); a.quadTo(x, h, x, h - r); a.lineTo(x, r); a.quadTo(x, 0, x + r, 0);
    p.setPen(Qt::NoPen); p.setBrush(c); p.drawPath(a); QPainterPath d; d.moveTo(x + w - s, 0); d.lineTo(x + w, s); d.lineTo(x + w - s + 2.4 * u, s); d.quadTo(x + w - s, s, x + w - s, s - 2.4 * u); d.closeSubpath(); QColor cl(255, 255, 255, 90); p.setBrush(cl); p.drawPath(d);
    const QRectF z(x, 9 * u, w, h - 10 * u); if (t == "zip") { cremallera(p, x + w * .47, 3 * u, 2.7 * u); return; } if (t == "img" || t == "vid" || t == "aud") { glifo(p, z, k.second, 19 * u, Qt::white); return; }
    const QString l = e.isEmpty() ? k.second : e; if (l == "code") { glifo(p, z, l, 18 * u, Qt::white); return; } if (l.isEmpty()) return; QFont f("MiSans Latin"); f.setWeight(QFont::DemiBold); f.setPixelSize(int((l.size() == 1 ? 17 : l.size() < 3 ? 14 : l.size() == 3 ? 11.5 : 9) * u)); p.setFont(f); p.setPen(Qt::white); p.drawText(z, Qt::AlignCenter, l);
}
QImage pintaIcono(const QString &id, int L) {
    QImage i(L, L, QImage::Format_ARGB32_Premultiplied); i.fill(Qt::transparent); QPainter p(&i); p.setRenderHints(QPainter::Antialiasing | QPainter::TextAntialiasing); const QStringList q = id.split('.');
    if (q[0] == "carpeta") carpeta(p, L, q.value(1)); else if (q[0] == "hoja") hoja(p, L, q.value(1), q.value(2));
    else if (q[0] == "cuadro") { p.setPen(Qt::NoPen); p.setBrush(QColor("#" + q.value(1))); p.drawRoundedRect(QRectF(0, 0, L, L), L * .27, L * .27); if (q.value(2) == "zip") cremallera(p, L * .5, L * .14, L * .1); else glifo(p, QRectF(0, 0, L, L), q.value(2), L * .7, Qt::white); }
    return i;
}
// ---- iconos de aplicaciones, los mismos que en Ajustes: un indice nombre -> archivo del tema propio, hicolor y pixmaps
static int nota(const QString &r) { if (r.contains("/scalable/")) return 90; if (r.contains("symbolic")) return 1; static const QHash<QString, int> t{{"48", 60}, {"64", 95}, {"72", 88}, {"96", 98}, {"128", 100}, {"256", 85}, {"192", 86}, {"512", 50}, {"32", 40}, {"24", 20}, {"22", 19}, {"16", 10}}; for (const QString &p : r.split('/')) { const QString n = p.section('x', 0, 0); if (t.contains(n)) return t[n]; } return 30; }
static QString archivoDe(const QString &n) {
    static std::once_flag f; static QHash<QString, QPair<int, QString>> h;
    std::call_once(f, [] { const QString d = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + "/icons"; int peso = 3000; for (const QString &raiz : {d + "/HyperOS", d + "/hicolor", QString("/usr/share/icons/hicolor"), QString("/usr/share/pixmaps")}) { QDirIterator i(raiz, {"*.png", "*.svg", "*.xpm"}, QDir::Files, QDirIterator::Subdirectories | QDirIterator::FollowSymlinks); while (i.hasNext()) { const QString r = i.next(); if (r.contains("/mimetypes/") || r.contains("/actions/") || r.contains("/status/")) continue; const QString b = i.fileInfo().completeBaseName(); const int v = peso + nota(r.mid(raiz.size())); auto it = h.find(b); if (it == h.end() || it->first < v) h[b] = {v, r}; } peso -= 1000; } });
    if (n.startsWith('/')) return QFile::exists(n) ? n : QString(); QString k = n; if (k.endsWith(".png") || k.endsWith(".svg") || k.endsWith(".xpm")) k.chop(4); return h.value(k).second;
}
static QImage iconoApp(const QString &id, int L) {   // GIcon en texto: un nombre, una ruta o «. GThemedIcon a b c»
    QString f; for (const QString &n : id.startsWith(". GThemedIcon ") ? id.mid(14).split(' ', Qt::SkipEmptyParts) : QStringList{id}) if (!(f = archivoDe(QUrl::fromPercentEncoding(n.toUtf8()))).isEmpty()) break;
    if (f.isEmpty()) return {}; QImageReader l(f); l.setDecideFormatFromContent(true); const QSize o = l.size(); if (o.isValid()) { if (qint64(o.width()) * o.height() > 200000000) return {}; if (f.endsWith(".svg")) l.setScaledSize(o.scaled(L, L, Qt::KeepAspectRatio)); }
    const QImage i = l.read(); return i.isNull() || qMax(i.width(), i.height()) == L ? i : i.convertToFormat(QImage::Format_ARGB32_Premultiplied).scaled(L, L, Qt::KeepAspectRatio, Qt::SmoothTransformation);
}
QImage Iconos::requestImage(const QString &id, QSize *t, const QSize &p) { const int L = qMax(16, p.width()); const QImage i = id.startsWith("app/") ? iconoApp(QUrl::fromPercentEncoding(id.mid(4).toUtf8()), L) : pintaIcono(id, L); if (t) *t = i.size(); return i; }
QSize tamImagen(const QString &r) { QImageReader l(r); QSize s = l.size();
    if (!s.isValid()) { QProcess p; p.setStandardErrorFile(QProcess::nullDevice()); p.start("ffprobe", {"-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height", "-of", "csv=p=0", "file:" + r}); if (p.waitForFinished(900)) { const auto c = p.readAllStandardOutput().trimmed().split(','); if (c.size() >= 2) return QSize(c[0].toInt(), c[1].toInt()); } else p.kill(); return {}; }
    if (l.transformation() & QImageIOHandler::TransformationRotate90) s.transpose(); return s; }

static QByteArray corre(const QString &prog, const QStringList &a, const std::atomic<bool> &para) { QProcess p; p.setStandardErrorFile(QProcess::nullDevice()); p.setStandardInputFile(QProcess::nullDevice()); p.start("nice", QStringList{"-n", "12", prog} + a); QByteArray b; for (int i = 0; i < 100 && p.state() != QProcess::NotRunning; i++) { p.waitForFinished(100); b += p.readAllStandardOutput(); if (para || b.size() > 40000000) break; } if (p.state() != QProcess::NotRunning) { p.kill(); p.waitForFinished(1000); return {}; } return b + p.readAllStandardOutput(); }
static QImage saca(const QString &r, int tipo, int L, const std::atomic<bool> &para) {
    if (tipo == Video) { QImage i = QImage::fromData(corre("ffmpeg", {"-v", "error", "-nostdin", "-threads", "1", "-ss", "2", "-i", "file:" + r, "-frames:v", "1", "-vf", QString("scale=%1:%1:force_original_aspect_ratio=decrease").arg(L), "-f", "image2pipe", "-c:v", "bmp", "-"}, para)); if (i.isNull() && !para) i = QImage::fromData(corre("ffmpeg", {"-v", "error", "-nostdin", "-threads", "1", "-i", "file:" + r, "-frames:v", "1", "-vf", QString("scale=%1:%1:force_original_aspect_ratio=decrease").arg(L), "-f", "image2pipe", "-c:v", "bmp", "-"}, para)); return i; }
    if (tipo == Pdf) return QImage::fromData(corre("pdftoppm", {"-f", "1", "-l", "1", "-singlefile", "-scale-to", QString::number(L), r}, para));
    QImageReader l(r); l.setAutoTransform(true); l.setDecideFormatFromContent(true); const QSize s = l.size(); if (s.isValid() && qint64(s.width()) * s.height() > 200000000) return {}; if (s.isValid() && (s.width() > L || s.height() > L)) l.setScaledSize(s.scaled(L, L, Qt::KeepAspectRatio)); else if (s.isValid() && r.endsWith(".svg", Qt::CaseInsensitive)) l.setScaledSize(s.scaled(L, L, Qt::KeepAspectRatio)); QImage i = l.read();
    // webp, avif, heic, tiff y jxl: Qt no trae lector para ellos, ffmpeg si
    if (i.isNull() && !para) i = QImage::fromData(corre("ffmpeg", {"-v", "error", "-nostdin", "-threads", "1", "-i", "file:" + r, "-frames:v", "1", "-vf", QString("scale='min(%1,iw)':'min(%1,ih)':force_original_aspect_ratio=decrease").arg(L), "-f", "image2pipe", "-c:v", "png", "-compression_level", "1", "-"}, para));
    return i;
}
// cache compartida del escritorio (~/.cache/thumbnails), la misma que usa Thunar
static QImage mini(const QString &r, qint64 fecha, int tipo, const std::atomic<bool> &para) {
    const QByteArray uri = QUrl::fromLocalFile(r).toEncoded(); const QString dir = QStandardPaths::writableLocation(QStandardPaths::GenericCacheLocation) + "/thumbnails/large", f = dir + "/" + QCryptographicHash::hash(uri, QCryptographicHash::Md5).toHex() + ".png";
    { QImage i(f); if (!i.isNull() && i.text("Thumb::MTime").toLongLong() == fecha) return i; } if (para) return {}; QImage i = saca(r, tipo, 256, para); if (i.isNull() || para) return i;
    if (!r.startsWith(dir) && !r.contains("/Trash/files/")) { QDir().mkpath(dir); QImage c = i; c.setText("Thumb::URI", QString::fromLatin1(uri)); c.setText("Thumb::MTime", QString::number(fecha)); c.setText("Software", "hyper-archivos"); const QString t = f + "." + QString::number(QRandomGenerator::global()->generate(), 16); if (c.save(t, "PNG", 60)) { QFile::setPermissions(t, QFile::ReadOwner | QFile::WriteOwner); if (::rename(QFile::encodeName(t).constData(), QFile::encodeName(f).constData())) QFile::remove(t); } } return i;
}
class Respuesta : public QQuickImageResponse {
public:
    std::shared_ptr<std::atomic<bool>> para = std::make_shared<std::atomic<bool>>(false); QImage i;
    QString errorString() const override { return i.isNull() ? QStringLiteral("sin miniatura") : QString(); }
    QQuickTextureFactory *textureFactory() const override { return QQuickTextureFactory::textureFactoryForImage(i); } void cancel() override { *para = true; }
};
Miniaturas::Miniaturas() { pozo.setMaxThreadCount(2); pozo.setThreadPriority(QThread::LowPriority); }
QQuickImageResponse *Miniaturas::requestImageResponse(const QString &id, const QSize &p) {
    auto *q = new Respuesta; auto para = q->para; const int L = qMax(16, p.width());
    pozo.start([=] { // clave: ruta|fecha|tipo[|g]. con g, imagen grande para la vista previa
        if (!*para) { QStringList k = QUrl::fromPercentEncoding(id.toUtf8()).split('|'); const bool gr = k.last() == "g", en = k.last() == "p"; if (gr || en) k.removeLast(); if (k.size() < 3) { Q_EMIT q->finished(); return; } const int tipo = k.takeLast().toInt(); const qint64 fecha = k.takeLast().toLongLong(); const QString r = k.join('|'); QImage i;
            if (gr) i = saca(r, tipo, L, *para);
            else if (en) i = mini(r, fecha, tipo, *para); // entera, sin recortar: lo primero que ensena el visor
            else { i = mini(r, fecha, tipo, *para); if (!i.isNull()) { const int m = qMin(i.width(), i.height()); i = i.copy((i.width() - m) / 2, tipo == Pdf ? 0 : (i.height() - m) / 2, m, m).scaled(L, L, Qt::IgnoreAspectRatio, Qt::SmoothTransformation).convertToFormat(QImage::Format_ARGB32_Premultiplied); QImage o(L, L, QImage::Format_ARGB32_Premultiplied); o.fill(Qt::transparent); { QPainter g(&o); g.setRenderHint(QPainter::Antialiasing); g.setPen(Qt::NoPen); g.setBrush(QBrush(i)); const qreal rr = qBound(5.0, L * .07, 10.0); g.drawRoundedRect(QRectF(0, 0, L, L), rr, rr); } i = o; } }
            q->i = i; } Q_EMIT q->finished(); });
    return q;
}
