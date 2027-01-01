#pragma once

#include <QObject>
#include <QQmlExtensionPlugin>
#include <QWindow>

class BlurHelper : public QObject
{
    Q_OBJECT
public:
    explicit BlurHelper(QObject *parent = nullptr);

    Q_INVOKABLE void setBlur(QWindow *window, bool enable, int x, int y, int width, int height, int radius);
};

class KGlassBlurPlugin : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override;
};
