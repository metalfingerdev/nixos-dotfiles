import "colour" as c;
# The login screen's share of the theme: its accent and red (greeter/shell.qml in the quickshell repo), and
# the cursor its start script hands cage
{ primary: c::slot($tweaks; "primary"; .primary), onPrimary: c::slot($tweaks; "onPrimary"; .onPrimary),
  bad: c::slot($tweaks; "bad"; .bad), cursor: $tokens.cursor }
