unit route.acbr.ofx;

{$mode Delphi}{$H+}

interface

uses
  method.acbr.ofx,
  jsonconvert,
  fpjson,
  Horse,
  Horse.Commons,
  Classes,
  SysUtils,
  resource.strings.global,
  resource.strings.msg,
  resource.strings.routes;

procedure GetModeloOFXImportar(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
procedure PostOFXImportar(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);

procedure regRouter;

implementation

procedure EnviarErro(Res: THorseResponse; const AMensagem: string);
begin
  Res.ContentType(TMimeTypes.ApplicationJSON.ToString)
     .Status(400)
     .Send(TJSONTools.JsonAndFree(TJSONObject.Create([
       RSStatusField, RSStatusErro,
       RSMessageField, AMensagem
     ])));
end;

procedure GetModeloOFXImportar(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  Ac: TACBRModelosJSONOFX;
begin
  Ac := TACBRModelosJSONOFX.Create;
  try
    Res.ContentType(TMimeTypes.ApplicationJSON.ToString).Send(TJSONTools.JsonAndFree(Ac.ModelImportar));
  finally
    Ac.Free;
  end;
end;

procedure PostOFXImportar(Req: THorseRequest; Res: THorseResponse; Next: TNextProc);
var
  LData: TJSONData;
  O: TJSONObject;
  Ac: TACBRBridgeOFX;
begin
  LData := nil;
  try
    LData := GetJSON(Req.Body);
  except
    on E: Exception do
    begin
      EnviarErro(Res, RSInvalidJSONBodyError + ' ' + E.Message);
      Exit;
    end;
  end;

  if not Assigned(LData) or not (LData is TJSONObject) then
  begin
    FreeAndNil(LData);
    EnviarErro(Res, RSInvalidJSONBodyError);
    Exit;
  end;

  O := TJSONObject(LData);
  Ac := TACBRBridgeOFX.Create;
  try
    try
      Res.ContentType(TMimeTypes.ApplicationJSON.ToString).Send(TJSONTools.JsonAndFree(Ac.Importar(O)));
    except
      on E: Exception do
        EnviarErro(Res, E.Message);
    end;
  finally
    O.Free;
    Ac.Free;
  end;
end;

procedure regRouter;
begin
  THorse.Get(RSModeloOFXImportarRoute, GetModeloOFXImportar);
  THorse.Post(RSOFXImportarRoute, PostOFXImportar);
end;

end.
