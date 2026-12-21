# Stream the fifine SC3 microphone to the Windows gaming PC over VBAN, so it can
# be selected as a recording device there while Moonlight streams the game back.
#
# Why not USB/IP: USB audio uses isochronous endpoints, which do not survive
# being tunnelled over TCP, and usbip would also take the mic away from Linux
# entirely. PipeWire capture sources allow multiple simultaneous consumers, so
# this sends a copy while local Linux apps keep using the mic normally.
#
# Why VBAN rather than RTP: the RTP path worked but required VLC on Windows as
# the receiver, which had to be started by hand and added well over 50ms of
# buffering on top of the transport. VBAN is VB-Audio's own protocol, so VBAN
# Receptor on Windows sits in the tray, starts with the session, and feeds a
# VB-Audio cable directly. No SDP file and no payload-type matching either.
#
# Off by default -- deliberately not wantedBy any target, since this transmits
# microphone audio to another machine. Start it when you want it:
#   systemctl --user start mic-to-windows
#   systemctl --user stop  mic-to-windows
#
# Windows side: install VBAN Receptor, set the incoming stream name to match
# sessName below, and point its output at "CABLE Input". Apps then select
# "CABLE Output" as their microphone. Allow inbound UDP 6980.
{pkgs, ...}: let
  # Windows gaming PC. Consider a static DHCP reservation -- if this address
  # moves, the stream silently goes nowhere rather than erroring. PipeWire
  # parses this with inet_pton, so a hostname will NOT work here.
  hostIp = "192.168.1.67";
  vbanPort = 6980; # VBAN default; Receptor expects this unless told otherwise

  # VBAN identifies streams by name, not by port. Keep this under 16 characters
  # and identical to what Receptor is configured to listen for.
  sessName = "micstream";

  # Tapping the raw mic directly. easyeffects_source yields the post-processing
  # signal and is the nicer tap point, but it only carries audio while the
  # EasyEffects input pipeline is actually routing the fifine. Switch back to
  # "easyeffects_source" once that is reliable.
  captureSource = "alsa_input.usb-MV-SILICON_fifine_SC3_20190808-00.analog-stereo";
  sinkNodeName = "vban-mic-send";

  # VBAN wants little-endian, unlike the RTP sink's big-endian L16.
  audioRate = 48000;
  audioChannels = 2;
in {
  # Creates an Audio/Sink that transmits anything routed into it as VBAN.
  # Always present but inert: no audio routed in means no packets on the wire.
  xdg.configFile."pipewire/pipewire.conf.d/50-vban-mic-sink.conf".text = ''
    context.modules = [
      {
        name = libpipewire-module-vban-send
        args = {
          destination.ip = "${hostIp}"
          destination.port = ${toString vbanPort}
          sess.name = "${sessName}"
          audio.format = "S16LE"
          audio.rate = ${toString audioRate}
          audio.channels = ${toString audioChannels}
          # Tighter than the 20ms default to trim transmit-side buffering.
          sess.min-ptime = 2
          sess.max-ptime = 10
          stream.props = {
            node.name = "${sinkNodeName}"
            node.description = "VBAN mic to Windows"
            media.class = "Audio/Sink"
          }
        }
      }
    ]
  '';

  systemd.user.services.mic-to-windows = {
    Unit = {
      Description = "Stream mic to the Windows PC over VBAN";
      After = ["pipewire.service"];
      Requires = ["pipewire.service"];
    };
    Service = {
      ExecStart = ''
        ${pkgs.pipewire}/bin/pw-loopback \
          --name mic-to-windows \
          --capture ${captureSource} \
          --playback ${sinkNodeName} \
          --latency 10
      '';
      Restart = "on-failure";
    };
    # No Install.WantedBy: start this by hand, see the header comment.
  };
}
