Option Explicit

Dim fso, shell, dir, py, launcher
Set fso = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")

dir = fso.GetParentFolderName(WScript.ScriptFullName)
py = dir & "\runtime\python\pythonw.exe"
launcher = dir & "\launcher.py"

If Not fso.FileExists(py) Then
  MsgBox "Runtime not found: " & py & vbCrLf & "Please extract the full startup package again.", 16, "TodayEatWhat"
  WScript.Quit 1
End If
If Not fso.FileExists(launcher) Then
  MsgBox "Launcher not found: " & launcher & vbCrLf & "Please extract the full startup package again.", 16, "TodayEatWhat"
  WScript.Quit 1
End If

shell.CurrentDirectory = dir
' Let the launcher start services in the background; the browser is opened
' from this script (the user's shell context) once the services are ready.
shell.Run """" & py & """ """ & launcher & """ --no-browser", 0, False

Dim http, i, ready, frontReady, url
url = "http://127.0.0.1:5173/index.html"
ready = False
frontReady = False

Set http = CreateObject("MSXML2.ServerXMLHTTP.6.0")
' Wait up to 120 seconds (covers first-run database setup and slow startup).
For i = 1 To 240
  ready = False
  On Error Resume Next
  http.setTimeouts 1000, 1000, 1000, 1000
  http.open "GET", "http://127.0.0.1:8000/api/health", False
  http.send
  If Err.Number = 0 Then
    If http.status = 200 Then ready = True
  End If
  Err.Clear
  On Error GoTo 0
  If ready Then Exit For
  WScript.Sleep 500
Next

If ready Then
  For i = 1 To 20
    frontReady = False
    On Error Resume Next
    http.open "GET", url, False
    http.send
    If Err.Number = 0 Then
      If http.status = 200 Then frontReady = True
    End If
    Err.Clear
    On Error GoTo 0
    If frontReady Then Exit For
    WScript.Sleep 300
  Next
  If frontReady Then
    Set shell = CreateObject("Shell.Application")
    shell.ShellExecute url
  End If
End If

