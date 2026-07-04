# Sample plugin. Drop additional .ps1 files in
# ~/.config/jedashboard/plugins/ to extend the dashboard.
#
# Plugins call Add-JDPluginSection to register new sections.

Add-JDPluginSection -Name 'Weather' -Title 'Weather' -Producer {
    return @('clear sky 19°C', 'humidity 53%', 'wind 6 km/h')
} -After 'Identity'
