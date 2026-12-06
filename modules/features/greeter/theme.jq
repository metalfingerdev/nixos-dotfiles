import "colour" as c;
# The login screen's share of the palette: its accent and red (greeter/shell.qml in the quickshell repo)
{ primary: c::slot($tweaks; "primary"; .primary), onPrimary: c::slot($tweaks; "onPrimary"; .onPrimary),
  bad: c::slot($tweaks; "bad"; .bad) }
