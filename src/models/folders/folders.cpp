#include "folders.h"

#include <KLocalizedString>
#include <QBuffer>
#include <QIcon>
#include <QImageReader>
#include <QPainter>
#include <QDebug>
#include <QDir>
#include <QDirIterator>

#include <MauiKit4/FileBrowsing/fmstatic.h>

Folders::Folders(QObject *parent)
    : MauiList(parent)
{}

const FMH::MODEL_LIST &Folders::items() const
{
    return this->list;
}

void Folders::setFolders(const QList<QUrl> &folders)
{
    if (m_folders == folders)
        return;

    m_folders = folders;
    Q_EMIT this->foldersChanged();
}

QList<QUrl> Folders::folders() const
{
    return m_folders;
}

void Folders::refresh()
{
    this->setFolders(m_folders);
}

void Folders::componentComplete()
{
    connect (this, &Folders::foldersChanged, this, &Folders::setList);
    setList();
}

void Folders::setList()
{
    Q_EMIT this->preListChanged();
    this->list.clear();

    this->list << FMH::MODEL{{FMH::MODEL_KEY::PATH, QStringLiteral("safe:///")},
                             {FMH::MODEL_KEY::LABEL, i18n("Safe Folder")}};

    for (const auto &folder : (m_folders))
    {
        auto item = FMStatic::getFileInfoModel(folder);
        item[FMH::MODEL_KEY::PREVIEW] = getPreviews(item[FMH::MODEL_KEY::PATH]).join(",");
        this->list << item;
    }

    Q_EMIT this->postListChanged();
    Q_EMIT this->countChanged();
}

QString Folders::safePreview(const QUrl &handle, QColor background, const QColor &foreground, int size, int iconSize) const
{
    // CollageItem caches its sources. Give it only the obscured artwork.
    QImageReader reader(handle.isEmpty() ? QStringLiteral(":/pix.png") : handle.toLocalFile());
    reader.setScaledSize(QSize(size, size));
    const auto sample = reader.read().scaled(4, 4, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    QImage cover(size, size, QImage::Format_ARGB32_Premultiplied);
    cover.fill(background);
    QPainter painter(&cover);
    painter.setRenderHint(QPainter::SmoothPixmapTransform);
    painter.drawImage(cover.rect(), sample);
    background.setAlphaF(0.55);
    painter.fillRect(cover.rect(), background);

    auto lock = QIcon::fromTheme(QStringLiteral("object-locked")).pixmap(QSize(iconSize, iconSize), 1.0);
    QPainter tint(&lock);
    tint.setCompositionMode(QPainter::CompositionMode_SourceIn);
    tint.fillRect(lock.rect(), foreground);
    tint.end();
    painter.drawPixmap((size - lock.width()) / 2, (size - lock.height()) / 2, lock);
    painter.end();

    QByteArray bytes;
    QBuffer buffer(&bytes);
    buffer.open(QIODevice::WriteOnly);
    cover.save(&buffer, "PNG");
    return QStringLiteral("data:image/png;base64,") + QString::fromLatin1(bytes.toBase64());
}

QStringList Folders::getPreviews(const QString &path)
{
    QStringList res;
    const QString localPath = QUrl::fromUserInput(path).toLocalFile();

    qDebug() << "GET PREVIEWS" << path << localPath;

    QDirIterator it(localPath,
                    QStringList() << FMStatic::FILTER_LIST[FMStatic::FILTER_TYPE::IMAGE],
                    QDir::Files,
                    QDirIterator::NoIteratorFlags);

    while (it.hasNext() && res.size() < 4)
    {
        res << QUrl::fromLocalFile(it.next()).toString();
    }

    qDebug() << "GET PREVIEWS" << res;

    return res;
}


