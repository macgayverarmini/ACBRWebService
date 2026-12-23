program TestRunner;

{$mode objfpc}{$H+}

uses
  {$ifdef unix}
  cthreads,
  Math,
  {$endif}
  Interfaces, Classes, consoletestrunner, TestCTe, TestCTeRoundTrip, TestNFe, TestMDFe, TestDiversos, TestCertificados, TestNFSe, TestStreamTools, TestInternalApiKey, TestCTeModelosUnit, TestNFeModelosUnit, TestOFX;

type
  TMyTestRunner = class(consoletestrunner.TTestRunner)
  protected
    procedure WriteCustomHelp; override;
  end;

procedure TMyTestRunner.WriteCustomHelp;
begin
  writeln('Custom help for TestRunner');
end;

var
  Application: TMyTestRunner;
begin
  DefaultTextLineBreakStyle := tlbsCRLF;
  {$ifdef unix}
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision]);
  {$endif}
  Application := TMyTestRunner.Create(nil);
  Application.Initialize;
  Application.Run;
  Application.Free;
end.
