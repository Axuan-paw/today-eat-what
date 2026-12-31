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
shell.Run """" & py & """ """ & launcher & """", 0, False
