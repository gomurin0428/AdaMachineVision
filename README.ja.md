# AdaMachineVision

AdaMachineVision(AMV)は、Ada 2022 で書いたマシンビジョンライブラリです。

次のものを備えています。

- 座標空間ツリーを持つ画像
- 図形と領域
- ビジョンツール:ブロブ解析、キャリパ、直線と円の検出、寸法測定とフィット、画像処理、相関サーチ、幾何パターンの位置決め、フィクスチャとキャリブレーション

ツール(たとえば `Ks_Blob_Tool`)は、入力画像と実行パラメータを持ちます。`Run` を呼ぶと、結果と実行状態がツールに残ります。

ロジックは SPARK で書き、実行時エラーが起きないことを証明しています。同じカーネルが、そのまま C API になります。コアはほかのライブラリに依存しません。任意の Linux/Windows 向け GigE Vision アダプタは SPARK カーネルと C API の外にあり、Aravis 0.8 を使います([`optional/aravis/README.md`](optional/aravis/README.md))。同じく任意の AMV Flow は、ツールをノードのフローとしてコードなしで組んで実行するもので、エディターとオペレーター画面があります([`optional/flow/README.md`](optional/flow/README.md)、[`optional/flow_editor/README.md`](optional/flow_editor/README.md))。

## 検出例

サンプルプログラムが書き出した画像です。入力の写真の上に、AMV のツールが見つけたものを描いています。緑はツールが見つけたもの、水色とマゼンタはツールが探した範囲、赤は外したものです。

| 基板がどう置かれていても測る | 同じ種類のものを複数見つける |
|---|---|
| ![上下が逆に置かれた基板。4 つの穴を緑の円で囲み、2 本の外形線を橙で示し、幅をマゼンタのキャリパで測っている](docs/images/pcb_gauging_3_measured.png) | ![4 つのティーライト。それぞれの縁を緑の円で囲み、半径を添えている](docs/images/candle_rims_3_measured.png) |
| Shape Match が基板を見つけます(この写真では上下が逆)。その姿勢を使って、別の基板で一度だけ教えた位置にツールを置きます。Find Circle が 4 つの穴を、Find Line が 2 本の外形線を、Caliper が幅を測ります。 | Shape Match が 4 つのティーライトを見つけます。それぞれの姿勢で Find Circle を置き、縁の円を測ります。 |

| コインを数える | 細胞核を数えて、数を確かめる |
|---|---|
| ![24 枚のコイン。1 枚ずつ緑の輪郭で囲み、番号を付けている](docs/images/coin_count_result.png) | ![顕微鏡で撮った細胞核。ブロブを緑の輪郭で囲み、自分のブロブがない核に橙の十字を付けている](docs/images/nuclei_count_result.png) |
| 背景は上のほうが明るく、しきい値だけではコインと背景がつながります。先にトップハットで背景を平らにすると、Blob が 24 枚のコインを見つけます。 | 人が手で描いた核は 115 個で、Blob が見つけたブロブは 98 個です。橙の十字は、自分のブロブがない 17 個の核です。Blob は接している核を分けません。暗すぎてしきい値に届かない核もあります。 |

| Find Circle が穴を求める仕組み | 同じ設定で 6 枚の基板を測る |
|---|---|
| ![穴の拡大図。穴のまわりの 48 本のキャリパ、そのエッジ点、当てはめた円を描いている](docs/images/pcb_gauging_4_hole.png) | ![6 枚の基板。それぞれに穴、外形線、幅を描いている](docs/images/pcb_gauging_boards.png) |
| 48 本のキャリパ(水色)が穴の縁を横切ります。見つけたエッジ点に円(緑)を当てはめ、円から遠い点(赤)は外します。黄色の円は、姿勢から決めたツールの開始位置です。 | パターンもツールの設定も 1 組だけです。基板はずれたり回ったりしていて、1 枚は上下が逆です。 |

各サンプルの手順ごとの画像、設定、測定値は [`examples/real_images/README.md`](examples/real_images/README.md)(英語)にあります。合成画像を使うサンプルは [`examples/README.md`](examples/README.md)(英語)にあります。

写真の出典は次のとおりです。グレーに変換して大きさを変え、AMV の結果を描き込んでいます。画像ごとの出典とライセンスは [`docs/images/README.md`](docs/images/README.md)(英語)に載せています。

- VisA(Zou ほか、ECCV 2022。Amazon。CC BY 4.0)
- BBBC039(Broad Bioimage Benchmark Collection。CC0 1.0)
- scikit-image の `coins`(Brooklyn Museum 所蔵。既知の著作権上の制限はありません)

## 現状

版 0.2.2 です(C の ABI の版は 3)。各リリースの内容とその後の変更は `CHANGELOG.md`(英語)に記録しています。

- **コア:** 実装とテストが済んでいるのは次のとおりです。
  - 変換、座標空間ツリー
  - 8/16 ビットのグレー画像とプレーナカラー画像
  - 画像ファイル(PNM、BMP)
  - 図形と領域、浮動小数点の画像演算、幾何のフィット
  - ツールの枠組み
- **ビジョンツール:** 次のツールの実装とテストが済んでいます。
  - Blob、Caliper、Find Line / Find Circle
  - Dimensioning(測定ツール、フィット、形状生成ツール)
  - Image Processing(フィルタ系、1 画像のオペレータ、幾何系)
  - NCC Search、Shape Match
  - CalibFix(Fixture、N 点キャリブレーション、チェッカーボード・キャリブレーション)
  - Code Reader(1 次元バーコード:EAN-13、EAN-8、UPC-A、UPC-E、Code 128、Code 39、ITF。2 次元コード:Data Matrix、QR コード。向きは任意)
  - ToolGroup / ToolBlock

  各ツールの内容、既定値、対応していない機能は、それぞれのパッケージの仕様(`src/amv-blob.ads` など)に書いています。Shape Match の探索は、公開文献に基づく AMV 独自の手法です(`src/amv-kernels-shape_match.ads` に説明があります)。
- **証明:** ロジックはすべて SPARK のカーネルにあります。どのカーネルも、任意の入力で実行時エラーが起きないことを gnatprove で証明しています。`docs/PROOF.md` に挙げた性質については、機能的な正しさも証明しています。チェックは 39444 項目で、すべて証明済みです。`pragma Assume` も、正当化で済ませたチェックもありません。証明していない部分(薄い Ada API、画素の共有の参照カウント、確保・C のメモリとのコピー・ストリームの変換を行う小さな補助)は、同じファイルに列挙しています。
- **未対応:** OCR。1 次元バーコード、Data Matrix、QR コードは、0.2.0 で追加した Code Reader で読めます。

## 設計の要点

- **カーネル:** ロジックはすべて SPARK のカーネル(`AMV.Kernels.*`)に置きます。
  - 入口は C 互換の型を受け取り、入力をすべて検査し、失敗を例外ではなく状態値で返します。
  - 入口は C の呼び出し規約で公開しています。つまり、**カーネルの入口がそのまま C API です**(`include/amv.h`)。
- **Ada の API:** `AMV.Transforms`、`AMV.Images` などは、入口を呼んで、失敗の状態値を対応する `Ks_` 例外に変えるだけの薄い層です。薄さは `make check` で確かめています。
- 拘束力のある規則は `docs/DESIGN.md` にあります。

## 例

```ada
with Ada.Text_IO;
with AMV;
with AMV.Image_File;
with AMV.Images;
with AMV.Misc;
with AMV.Transforms;

procedure Quick_Look is
   Image : AMV.Images.Ks_Image_8_Grey := AMV.Images.Create (64, 48);
   X, Y  : AMV.Real;
begin
   Image.Set_Pixel (X => 10, Y => 20, Value => 255);

   --  ルートの下に fixture 空間を作る。変換は fixture の座標をルート
   --  (親)の座標へ写す(Parent_From_New)。fixture の原点はルートの
   --  (5, 3) にあり、軸は 30 度回っている。
   Image.Coordinate_Space_Tree.Add_Space
     ("@", "Fixture",
      AMV.Transforms.Create_Rigid (AMV.Misc.Deg_To_Rad (30.0), 5.0, 3.0));
   Image.Set_Selected_Space_Name ("@\Fixture");

   --  画素 (10, 20) の中心は、選択中の空間でどこか。
   Image.Get_Transform (".", "#").Map_Point (10.0, 20.0, X, Y);
   Ada.Text_IO.Put_Line (X'Image & Y'Image);

   AMV.Image_File.Write_Image ("quick_look.pgm", Image);
end Quick_Look;
```

出力は ` 1.28301270189222E+01 1.22224318643355E+01` です。画素 (10, 20) の中心は、fixture の座標でおよそ (12.83, 12.22) にあります。プログラム全体は `examples/quick_look.adb` にあります。C からは、同じ変換を `ks_transform_2d_linear_*` 関数として使えます(`include/amv.h`)。

## Alire

ライブラリは Alire の crate `amv` です([`alire.toml`](alire.toml))。Alire のコミュニティインデックスに登録されたあとは、次のコマンドでプロジェクトに追加できます。

```
alr with amv
```

使う側のプロジェクトに、言語の版を指定するスイッチは要りません。GNAT の既定の Ada 2012 のままで使えます。crate がビルドするのはライブラリ(`amv.gpr`)だけです。サンプル、カメラのアダプタ、AMV Flow は、このリポジトリからビルドします。ライセンスは同じで、商用利用には商用ライセンスが必要です([ライセンス](#ライセンス))。

## ビルド

**必要なもの:**

- GNAT 16.1 と gprbuild 26(GNAT FSF builds や Alire など)
- 証明には gnatprove 16.1
- GNAT 16 より古い GNAT には対応していません。
- コアにほかの依存はありません。任意の GigE Vision アダプタには Aravis 0.8 の開発ファイルと pkg-config が必要です。
- Windows では MSYS2 MINGW64 を使います。Aravis、GNAT、gprbuild の依存関係とテスト手順は [`optional/aravis/README.md`](optional/aravis/README.md) を参照してください。

```
make build       # ライブラリ:build/lib/libamv.a
make test        # Ada のテストと C API のテスト
make check       # 警告をエラーとして全部ビルドし、API の薄さを検査する
make prove       # SPARK のカーネルを証明する(gnatprove)
make mutation-diff  # 変更した行をミューテーションテストにかける(AdaMutant)
make examples    # build/bin/quick_look、blob_inspection など
make run-examples  # サンプルを実行し、結果を確かめる
make test-real-images  # 公開画像を取得して実画像テストを実行する
make run-real-image-examples  # その画像でサンプルを実行する
make pictures    # docs/images の結果画像を作り直す
make build-aravis  # 任意の Aravis カメラアダプタとサンプルをビルド
make test-aravis   # fake camera とクライアントを loopback のみに隔離してテスト
# make example-aravis CAMERA_ID=192.168.1.20 IMAGE=capture.pgm
```

テストはリポジトリのルートから実行してください(`tests/output/` に書き出すものがあります)。

## リポジトリの構成

```
src/             ライブラリ:AMV.*(Ada の API)と AMV.Kernels.*(SPARK のカーネル)
include/amv.h    C API
tests/           Ada のテスト(test_suite が全部を全契約の検査つきで、
                 test_suite_library がライブラリと同じ方針で実行)と
                 tests/c(C API)
examples/        サンプルプログラム。examples/real_images は写真を使うもの
tools/           開発用のツール(API の薄さの検査)
optional/aravis/ 任意の Aravis GigE Vision アダプタとテスト
optional/flow/   任意の AMV Flow のエンジン、amv_flow コマンド、C API
optional/flow_editor/
                 AMV Flow のエディターとオペレーター画面(Java)
docs/            DESIGN.md(拘束力のある規則)、PROOF.md、
                 images/(README に載せている結果画像)、
                 handoff/(計画とメモ。日本語)
```

## ドキュメント

- `docs/DESIGN.md`:すべてのパッケージが従う設計規則。9 節は SPARK のカーネルと C API の規則です。
- `docs/PROOF.md`:何を証明し、何を信頼していて、どこに限界があるか。
- `CHANGELOG.md`:各リリースの内容と変更点(英語)。
- `examples/README.md` と `examples/real_images/README.md`:サンプルと、その検出結果の画像(英語)。
- `tests/real_images/README.md`:実画像テストの画像とライセンス、調整用と評価用を分ける手順。
- `docs/images/README.md`:結果画像の一覧と、元の写真の出典とライセンス(英語)。
- `optional/aravis/README.md`:任意の Mono8/Bayer8 GigE Vision アダプタ、Aravis 依存、ライフサイクル、loopback 限定テスト(英語)。
- `optional/flow/README.md`、`optional/flow_editor/README.md`:AMV Flow のフローのファイルと C API、エディター(英語)。

## ライセンス

AMV はデュアルライセンスです。

- **非商用の利用**は、[PolyForm Noncommercial License 1.0.0](LICENSE.md) のもとで無償です。個人の学習、趣味の制作、研究、教育のほか、ライセンスが挙げる非営利の組織による利用が当たります。
- **商用の利用**には、著作権者との有償の商用ライセンスが要ります。

2 つの選択肢と、商用ライセンスの問い合わせ先は [`LICENSING.ja.md`](LICENSING.ja.md) にあります。ソースは公開していますが、無償のライセンスが商用利用を除くので、「オープンソースの定義」でいうオープンソースではありません。
