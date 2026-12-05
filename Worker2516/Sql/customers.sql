SELECT DISTINCT
           'D' TIPOREG
          ,NVL(:branchDocument,'0') AS CGC
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS IDCLI
          ,CLI.CLIENTE
          ,(CLI.ENDERENT||', '||NVL(CLI.NUMEROENT,'S/N')) AS ENDERENT
          ,CLI.BAIRROENT
          ,(SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),1,5)||'-'||SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),6,3)) AS CEPENT
          ,NVL(PCCIDADE.NOMECIDADE,CLI.MUNICENT) AS MUNICENT
          ,CLI.ESTENT
          ,(SELECT PCCONTATO.NOMECONTATO
            FROM PCCONTATO
            WHERE PCCONTATO.CODCLI = VIEWS.CODCLI
              AND ROWNUM = 1) NOMERESPONSAVEL
          ,CLI.TELENT
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS CNPJCLI
          ,NVL(PCPRACA.ROTA,VIEWS.CODUSUR) AS ROTA
          ,'' FILLER
          ,CLI.CODATV1 AS CODATIV
          ,0 AS REPRSENTATIVIDADE
          ,CLI.TIPOFJ
      FROM PCFILIAL
          ,PCCLIENT CLI
          ,PCPRACA
          ,PCCIDADE
          ,(
    -------------------------------------------------------------
    -------------------------------------------------------------
    --Vendas faturadas
      SELECT PCNFSAID.NUMTRANSVENDA,
             PCNFSAID.CODFILIAL,
             PCNFSAID.CODFILIALNF,
             PCMOV.CODFILIALRETIRA,
             PCNFSAID.CHAVENFE,
             PCNFSAID.TIPOVENDA,
             PCNFSAID.NUMCUPOM,
             PCNFSAID.NUMNOTA,
             PCNFSAID.NUMPED,
             PCNFSAID.SERIE,
             PCNFSAID.CONDVENDA,
             PCNFSAID.DTSAIDA,
             PCNFSAID.DTENTREGA,
             PCNFSAID.DTHORASAIDA,
             PCNFSAID.DOCEMISSAO,
             PCNFSAID.CAIXA,
             1 TIPO_MOV_VENDA_VIEW, --Vendas faturadas usando filtro de PCNFSAID.DTSAIDA
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN 'S' ELSE 'N' END BONIFICADO,
             TRUNC(PCNFSAID.DTCANCEL) DTCANCELAMENTO,
             NVL(PCNFSAID.TIPOFRETE,'C') TIPOFRETE,
             PCNFSAID.PRAZOMEDIO,
             CASE WHEN NVL(PCNFSAID.CODCLI,0) = 0 THEN NVL(PCMOV.CODCLI,0) ELSE NVL(PCNFSAID.CODCLI,0) END CODCLI,
             ------------------------------------------------------
             CASE WHEN (PCMOV.CODOPER = 'SB')
                 OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT'))
             THEN
                    'B'
                WHEN (PCMOV.CODOPER = 'SR') THEN
                    'SR'
             ELSE
                    'V'
             END TIPO,
             ------------------------------------------------------
             PCFORNEC.CODFORNEC,
             PCFORNEC.FORNECEDOR,
             CASE WHEN NVL(PCNFSAID.CODUSUR,0) = 0 THEN NVL(PCMOV.CODUSUR,0) ELSE NVL(PCNFSAID.CODUSUR,0) END CODUSUR,
             PCNFSAID.CODSUPERVISOR,
             PCPRODUT.CODMARCA,
             PCPRODUT.CODEPTO,
             PCPRODUT.CODSEC,
             PCPRODUT.CODCATEGORIA,
             PCPRODUT.CODSUBCATEGORIA,
             PCPRODUT.TIPOMERC,
             PCPRODUT.IMPORTADO,
             ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) AS QTUNITFATOR,
             PCPRODUT.CUSTOREPTAB,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0)) LITRAGEM,
             PCMOV.CODPROD,
             PCPRODUT.CODPRODPRINC,
             PCMOV.NUMSEQ,
             PCMOV.IVA,
             PCMOV.PAUTA,
             PCPRODUT.DESCRICAO,
             PCPRODUT.EMBALAGEM,
             NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
             PCPRODUT.UNIDADE,
             PCPRODUT.UNIDADEMASTER,
             PCPRODUT.CODFAB,
             PCPRODUT.GTINCODAUXILIAR,
             PCPRODUT.CODAUXILIAR,
             PCPRODUT.GTINCODAUXILIAR2,
             PCPRODUT.CODAUXILIAR2,
             ------------------------------------------------------
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
                  TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
             --------------------------------------------------------
             PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
             ------------------------------------------------------
             (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDA,
             ------------------------------------------------------
                   ((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               0)) * (NVL(PCMOV.CUSTOFIN, 0))) VLCUSTOFIN,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
                   (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDIDA,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
             ((DECODE(PCMOV.CODOPER,
                    'S',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'SM',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'ST',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    0)) *
             (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT), 0))) VLVENDA,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *
               CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PBONIFIC,0))
                WHEN PCNFSAID.CONDVENDA = 14 AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PUNIT,0))
                 ELSE 0 END VLBONIFIC,
             ------------------------------------------------------
             (CASE WHEN PCNFSAID.CONDVENDA IN (5, 6, 11, 12) OR PCMOV.CODOPER = 'SB' THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
              ELSE
                  0
              END) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTBONIFIC,
             ------------------------------------------------------
             (NVL(PCPRODUT.PESOBRUTO,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESO,
             (NVL(PCPRODUT.PESOLIQ,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESOLIQ,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTVOLUME,
             PCNFSAID.CODCLI QTCLIPOS,
             PCNFSAID.NUMTRANSVENDA QTNUMTRANSVENDA,
                   NVL(PCMOV.PTABELA,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PTABELA,
             NVL(PCMOV.BASEICMS,0) BASEICMS,
             NVL(PCMOV.PERCICM,0) PERCICM,
             (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
             NVL(PCMOV.ICMSRESSARC,0) ICMSRESSARC,
             NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
             DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
             ------------------------------------------------------
             NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                      DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                 ELSE
                      DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                 END, 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
             ------------------------------------------------------
             DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNITCONT,
             ------------------------------------------------------
             (CASE WHEN PCMOV.CODOPER = 'SR' THEN
                 NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))
              ELSE
                 0
              END) QTSIMPLESREMESSA,
             ------------------------------------------------------
             PCMOV.NUMLOTE,
             PCMOV.CODFISCAL,
             PCPRODUT.SITTRIBUT,
             PCMOV.SITTRIBUT SITTRIBUTVENDA,
             NVL(PCMOV.BASEICST,0) BASEICST,
             (NVL(PCMOV.QTCONT,0) * NVL(PCMOV.BASEICMS,0)) VLBASE,
             (PCMOV.QTCONT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTCONT,
             (PCMOV.QT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QT,
             PCNFSAID.VLTOTGER,
             PCNFSAID.VLTOTAL,
             PCNFSAID.VLTABELA,
             NVL(PCMOV.PERCDESC,0) PERCDESC,
             NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
             NVL(PCMOV.VLREPASSE,0) VLREPASSE,
             PCMOV.CODDEVOL,
             ------------------------------------------------------
             CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
             ELSE
                0
             END VLACRESCIMO ,
             ------------------------------------------------------
             PCMOV.PERCIVA,
             NVL(PCMOV.PERCIPI,0) PERCIPI,
             NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
             PCMOV.PUNITCONT,
             NVL(PCMOV.PERCBASERED,0) PERCBASERED,
             PCNFSAID.CODCOB,
             PCNFSAID.CODPLPAG,
             PCNFSAID.NUMREGIAO,
             PCNFSAID.CODFORNECFRETE,
             PCMOV.PERCFRETE,
             NVL(PCMOV.VLPIS,0) AS VLPIS,
             NVL(PCMOV.PERPIS,0) AS PERPIS,
             NVL(PCMOV.VLCOFINS,0) AS VLCOFINS,
             NVL(PCMOV.PERCOFINS,0) AS PERCOFINS,
             NVL(PCMOV.VLFRETE,0) AS VLFRETE,
             NVL(PCMOV.VLFRETE_RATEIO,0) AS VLFRETE_RATEIO,
             NVL(PCMOV.PERCST,0) AS PERCST,
             NVL(PCMOV.ALIQICMS1,0) AS ALIQICMS1,
             NVL(PCMOV.ALIQICMS2,0) AS ALIQICMS2,
             NVL(PCMOV.CUSTOCONT,0) AS CUSTOCONT,
             NVL(PCMOV.CUSTOULTENT,0) AS CUSTOULTENT,
             NVL(PCMOV.CUSTOFIN,0) AS CUSTOFIN,
             NVL(PCMOV.CUSTOREAL,0) AS CUSTOREAL,
             NVL(PCMOV.VLOUTROS,0) AS VLOUTROS,
             PCMOV.BRINDE,
             NVL(PCMOV.VLOUTRASDESP,0) AS VLOUTRASDESP,
             PCMOV.CODOPER,
             PCPEDC.CODCLIRECEBEDOR,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  AS QUANTIDADE,
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))   AS VALORUNITARIO
            ,         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA
            ,(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
            ,(         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  * (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ) )  VALOR_TOTAL
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
            ,1 TIPOSELECT
            ,PCPEDC.ORIGEMPED
            ,PCPEDC.NUMPEDRCA
            ,PCPEDC.NUMPEDMKTPLACE
            ,PCPEDC.NUMPEDWEB
    FROM PCNFSAID
        ,PCMOV
        ,PCPRODUT
        ,PCFORNEC
        ,PCPEDC
    WHERE PCNFSAID.NUMTRANSVENDA = PCMOV.NUMTRANSVENDA
      AND PCNFSAID.NUMNOTA = PCMOV.NUMNOTA
      AND PCNFSAID.ESPECIE <> 'NP'
      AND PCMOV.CODOPER IN ('S','SM','SB')
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8,7)
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND (PCMOV.QT > 0 OR PCMOV.QTCONT > 0)
      AND (TRUNC(NVL(PCNFSAID.DTCANCEL,TO_DATE('01/01/1900','DD/MM/YYYY'))) <> PCNFSAID.DTSAIDA)
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCNFSAID.CODFILIAL = PCMOV.CODFILIAL
      AND PCNFSAID.DTSAIDA  BETWEEN :historyStart AND :endDate
      AND PCMOV.DTMOV  BETWEEN :historyStart AND :endDate
      AND PCNFSAID.DTCANCEL IS NULL
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
    -----------------------------------------------------------
    UNION ALL
    -----------------------------------------------------------
    --Vendas faturadas que estão canceladas
      SELECT PCNFSAID.NUMTRANSVENDA,
             PCNFSAID.CODFILIAL,
             PCNFSAID.CODFILIALNF,
             PCMOV.CODFILIALRETIRA,
             PCNFSAID.CHAVENFE,
             PCNFSAID.TIPOVENDA,
             PCNFSAID.NUMCUPOM,
             PCNFSAID.NUMNOTA,
             PCNFSAID.NUMPED,
             PCNFSAID.SERIE,
             PCNFSAID.CONDVENDA,
             PCNFSAID.DTSAIDA,
             PCNFSAID.DTENTREGA,
             PCNFSAID.DTHORASAIDA,
             PCNFSAID.DOCEMISSAO,
             PCNFSAID.CAIXA,
             2 TIPO_MOV_VENDA_VIEW, --Vendas canceladas usando filtro de PCNFSAID.DTSAIDA
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN 'S' ELSE 'N' END BONIFICADO,
             TRUNC(NVL(PCNFCAN.DATACANC,PCNFSAID.DTCANCEL)) DTCANCELAMENTO,
             NVL(PCNFSAID.TIPOFRETE,'C') TIPOFRETE,
             PCNFSAID.PRAZOMEDIO,
             CASE WHEN NVL(PCNFSAID.CODCLI,0) = 0 THEN NVL(PCMOV.CODCLI,0) ELSE NVL(PCNFSAID.CODCLI,0) END CODCLI,
             ------------------------------------------------------
             CASE WHEN (PCMOV.CODOPER = 'SB')
                 OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT'))
             THEN
                    'B'
                WHEN (PCMOV.CODOPER = 'SR') THEN
                    'SR'
             ELSE
                    'V'
             END TIPO,
             ------------------------------------------------------
             PCFORNEC.CODFORNEC,
             PCFORNEC.FORNECEDOR,
             CASE WHEN NVL(PCNFSAID.CODUSUR,0) = 0 THEN NVL(PCMOV.CODUSUR,0) ELSE NVL(PCNFSAID.CODUSUR,0) END CODUSUR,
             PCNFSAID.CODSUPERVISOR,
             PCPRODUT.CODMARCA,
             PCPRODUT.CODEPTO,
             PCPRODUT.CODSEC,
             PCPRODUT.CODCATEGORIA,
             PCPRODUT.CODSUBCATEGORIA,
             PCPRODUT.TIPOMERC,
             PCPRODUT.IMPORTADO,
             ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) AS QTUNITFATOR,
             PCPRODUT.CUSTOREPTAB,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0)) LITRAGEM,
             PCMOV.CODPROD,
             PCPRODUT.CODPRODPRINC,
             PCMOV.NUMSEQ,
             PCMOV.IVA,
             PCMOV.PAUTA,
             PCPRODUT.DESCRICAO,
             PCPRODUT.EMBALAGEM,
             NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
             PCPRODUT.UNIDADE,
             PCPRODUT.UNIDADEMASTER,
             PCPRODUT.CODFAB,
             PCPRODUT.GTINCODAUXILIAR,
             PCPRODUT.CODAUXILIAR,
             PCPRODUT.GTINCODAUXILIAR2,
             PCPRODUT.CODAUXILIAR2,
             ------------------------------------------------------
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
                  TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
             --------------------------------------------------------
             PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
             ------------------------------------------------------
             (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDA,
             ------------------------------------------------------
                   ((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               0)) * (NVL(PCMOV.CUSTOFIN, 0))) VLCUSTOFIN,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
                   (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDIDA,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
             ((DECODE(PCMOV.CODOPER,
                    'S',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'SM',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'ST',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    0)) *
             (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT), 0))) VLVENDA,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *
               CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PBONIFIC,0))
                WHEN PCNFSAID.CONDVENDA = 14 AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PUNIT,0))
                 ELSE 0 END VLBONIFIC,
             ------------------------------------------------------
             (CASE WHEN PCNFSAID.CONDVENDA IN (5, 6, 11, 12) OR PCMOV.CODOPER = 'SB' THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
              ELSE
                  0
              END) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTBONIFIC,
             ------------------------------------------------------
             (NVL(PCPRODUT.PESOBRUTO,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESO,
             (NVL(PCPRODUT.PESOLIQ,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESOLIQ,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTVOLUME,
             PCNFSAID.CODCLI QTCLIPOS,
             PCNFSAID.NUMTRANSVENDA QTNUMTRANSVENDA,
                   NVL(PCMOV.PTABELA,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PTABELA,
             NVL(PCMOV.BASEICMS,0) BASEICMS,
             NVL(PCMOV.PERCICM,0) PERCICM,
             (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
             NVL(PCMOV.ICMSRESSARC,0) ICMSRESSARC,
             NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
             DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
             ------------------------------------------------------
             NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                      DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                 ELSE
                      DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                 END, 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
             ------------------------------------------------------
             DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNITCONT,
             ------------------------------------------------------
             (CASE WHEN PCMOV.CODOPER = 'SR' THEN
                 NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))
              ELSE
                 0
              END) QTSIMPLESREMESSA,
             ------------------------------------------------------
             PCMOV.NUMLOTE,
             PCMOV.CODFISCAL,
             PCPRODUT.SITTRIBUT,
             PCMOV.SITTRIBUT SITTRIBUTVENDA,
             NVL(PCMOV.BASEICST,0) BASEICST,
             (NVL(PCMOV.QTCONT,0) * NVL(PCMOV.BASEICMS,0)) VLBASE,
             (PCMOV.QTCONT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTCONT,
             (PCMOV.QT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QT,
             PCNFSAID.VLTOTGER,
             PCNFSAID.VLTOTAL,
             PCNFSAID.VLTABELA,
             NVL(PCMOV.PERCDESC,0) PERCDESC,
             NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
             NVL(PCMOV.VLREPASSE,0) VLREPASSE,
             PCMOV.CODDEVOL,
             ------------------------------------------------------
             CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
             ELSE
                0
             END VLACRESCIMO ,
             ------------------------------------------------------
             PCMOV.PERCIVA,
             NVL(PCMOV.PERCIPI,0) PERCIPI,
             NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
             PCMOV.PUNITCONT,
             NVL(PCMOV.PERCBASERED,0) PERCBASERED,
             PCNFSAID.CODCOB,
             PCNFSAID.CODPLPAG,
             PCNFSAID.NUMREGIAO,
             PCNFSAID.CODFORNECFRETE,
             PCMOV.PERCFRETE,
             NVL(PCMOV.VLPIS,0) AS VLPIS,
             NVL(PCMOV.PERPIS,0) AS PERPIS,
             NVL(PCMOV.VLCOFINS,0) AS VLCOFINS,
             NVL(PCMOV.PERCOFINS,0) AS PERCOFINS,
             NVL(PCMOV.VLFRETE,0) AS VLFRETE,
             NVL(PCMOV.VLFRETE_RATEIO,0) AS VLFRETE_RATEIO,
             NVL(PCMOV.PERCST,0) AS PERCST,
             NVL(PCMOV.ALIQICMS1,0) AS ALIQICMS1,
             NVL(PCMOV.ALIQICMS2,0) AS ALIQICMS2,
             NVL(PCMOV.CUSTOCONT,0) AS CUSTOCONT,
             NVL(PCMOV.CUSTOULTENT,0) AS CUSTOULTENT,
             NVL(PCMOV.CUSTOFIN,0) AS CUSTOFIN,
             NVL(PCMOV.CUSTOREAL,0) AS CUSTOREAL,
             NVL(PCMOV.VLOUTROS,0) AS VLOUTROS,
             PCMOV.BRINDE,
             NVL(PCMOV.VLOUTRASDESP,0) AS VLOUTRASDESP,
             PCMOV.CODOPER,
             PCPEDC.CODCLIRECEBEDOR,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  AS QUANTIDADE,
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))   AS VALORUNITARIO
            ,         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA
            ,(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
            ,(         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  * (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ) )  VALOR_TOTAL
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
            ,1 TIPOSELECT
            ,PCPEDC.ORIGEMPED
            ,PCPEDC.NUMPEDRCA
            ,PCPEDC.NUMPEDMKTPLACE
            ,PCPEDC.NUMPEDWEB
    FROM PCNFSAID
        ,PCNFCAN
        ,PCMOV
        ,PCPRODUT
        ,PCFORNEC
        ,PCPEDC
    WHERE PCNFSAID.NUMTRANSVENDA = PCMOV.NUMTRANSVENDA
      AND PCNFSAID.NUMNOTA = PCMOV.NUMNOTA
      AND PCNFSAID.ESPECIE <> 'NP'
      AND PCMOV.CODOPER IN ('S','SM','SB')
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8,7)
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND (PCMOV.QT > 0 OR PCMOV.QTCONT > 0)
      AND (TRUNC(NVL(PCNFSAID.DTCANCEL,TO_DATE('01/01/1900','DD/MM/YYYY'))) <> PCNFSAID.DTSAIDA)
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND PCNFCAN.NUMTRANSVENDA = PCNFSAID.NUMTRANSVENDA
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCNFSAID.CODFILIAL = PCMOV.CODFILIAL
      AND PCNFSAID.DTSAIDA  BETWEEN :historyStart AND :endDate
      AND PCMOV.DTMOV  BETWEEN :historyStart AND :endDate
      AND PCNFSAID.DTCANCEL IS NOT NULL
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
    -----------------------------------------------------------
    UNION ALL
    -----------------------------------------------------------
    --Vendas canceladas
      SELECT PCNFSAID.NUMTRANSVENDA,
             PCNFSAID.CODFILIAL,
             PCNFSAID.CODFILIALNF,
             PCMOV.CODFILIALRETIRA,
             PCNFSAID.CHAVENFE,
             PCNFSAID.TIPOVENDA,
             PCNFSAID.NUMCUPOM,
             PCNFSAID.NUMNOTA,
             PCNFSAID.NUMPED,
             PCNFSAID.SERIE,
             PCNFSAID.CONDVENDA,
             PCNFSAID.DTSAIDA,
             PCNFSAID.DTENTREGA,
             PCNFSAID.DTHORASAIDA,
             PCNFSAID.DOCEMISSAO,
             PCNFSAID.CAIXA,
             3 TIPO_MOV_VENDA_VIEW, --Vendas canceladas usando filtro de PCNFCAN.DATACANC
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN 'S' ELSE 'N' END BONIFICADO,
             TRUNC(NVL(PCNFCAN.DATACANC,PCNFSAID.DTCANCEL)) DTCANCELAMENTO,
             NVL(PCNFSAID.TIPOFRETE,'C') TIPOFRETE,
             PCNFSAID.PRAZOMEDIO,
             CASE WHEN NVL(PCNFSAID.CODCLI,0) = 0 THEN NVL(PCMOV.CODCLI,0) ELSE NVL(PCNFSAID.CODCLI,0) END CODCLI,
             ------------------------------------------------------
             CASE WHEN (PCMOV.CODOPER = 'SB')
                 OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT'))
             THEN
                    'CB'
                WHEN (PCMOV.CODOPER = 'SR') THEN
                    'CSR'
             ELSE
                    'C'
             END TIPO,
             ------------------------------------------------------
             PCFORNEC.CODFORNEC,
             PCFORNEC.FORNECEDOR,
             CASE WHEN NVL(PCNFSAID.CODUSUR,0) = 0 THEN NVL(PCMOV.CODUSUR,0) ELSE NVL(PCNFSAID.CODUSUR,0) END CODUSUR,
             PCNFSAID.CODSUPERVISOR,
             PCPRODUT.CODMARCA,
             PCPRODUT.CODEPTO,
             PCPRODUT.CODSEC,
             PCPRODUT.CODCATEGORIA,
             PCPRODUT.CODSUBCATEGORIA,
             PCPRODUT.TIPOMERC,
             PCPRODUT.IMPORTADO,
             ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) AS QTUNITFATOR,
             PCPRODUT.CUSTOREPTAB,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0)) LITRAGEM,
             PCMOV.CODPROD,
             PCPRODUT.CODPRODPRINC,
             PCMOV.NUMSEQ,
             PCMOV.IVA,
             PCMOV.PAUTA,
             PCPRODUT.DESCRICAO,
             PCPRODUT.EMBALAGEM,
             NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
             PCPRODUT.UNIDADE,
             PCPRODUT.UNIDADEMASTER,
             PCPRODUT.CODFAB,
             PCPRODUT.GTINCODAUXILIAR,
             PCPRODUT.CODAUXILIAR,
             PCPRODUT.GTINCODAUXILIAR2,
             PCPRODUT.CODAUXILIAR2,
             ------------------------------------------------------
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
                  TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
             --------------------------------------------------------
             PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
             ------------------------------------------------------
             (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDA,
             ------------------------------------------------------
                   ((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               0)) * (NVL(PCMOV.CUSTOFIN, 0))) VLCUSTOFIN,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
                   (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDIDA,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
             ((DECODE(PCMOV.CODOPER,
                    'S',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'SM',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'ST',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    0)) *
             (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT), 0))) VLVENDA,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *
               CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PBONIFIC,0))
                WHEN PCNFSAID.CONDVENDA = 14 AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PUNIT,0))
                 ELSE 0 END VLBONIFIC,
             ------------------------------------------------------
             (CASE WHEN PCNFSAID.CONDVENDA IN (5, 6, 11, 12) OR PCMOV.CODOPER = 'SB' THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
              ELSE
                  0
              END) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTBONIFIC,
             ------------------------------------------------------
             (NVL(PCPRODUT.PESOBRUTO,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESO,
             (NVL(PCPRODUT.PESOLIQ,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESOLIQ,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTVOLUME,
             PCNFSAID.CODCLI QTCLIPOS,
             PCNFSAID.NUMTRANSVENDA QTNUMTRANSVENDA,
                   NVL(PCMOV.PTABELA,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PTABELA,
             NVL(PCMOV.BASEICMS,0) BASEICMS,
             NVL(PCMOV.PERCICM,0) PERCICM,
             (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
             NVL(PCMOV.ICMSRESSARC,0) ICMSRESSARC,
             NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
             DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
             ------------------------------------------------------
             NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                      DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                 ELSE
                      DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                 END, 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
             ------------------------------------------------------
             DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNITCONT,
             ------------------------------------------------------
             (CASE WHEN PCMOV.CODOPER = 'SR' THEN
                 NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))
              ELSE
                 0
              END) QTSIMPLESREMESSA,
             ------------------------------------------------------
             PCMOV.NUMLOTE,
             PCMOV.CODFISCAL,
             PCPRODUT.SITTRIBUT,
             PCMOV.SITTRIBUT SITTRIBUTVENDA,
             NVL(PCMOV.BASEICST,0) BASEICST,
             (NVL(PCMOV.QTCONT,0) * NVL(PCMOV.BASEICMS,0)) VLBASE,
             (PCMOV.QTCONT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTCONT,
             (PCMOV.QT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QT,
             PCNFSAID.VLTOTGER,
             PCNFSAID.VLTOTAL,
             PCNFSAID.VLTABELA,
             NVL(PCMOV.PERCDESC,0) PERCDESC,
             NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
             NVL(PCMOV.VLREPASSE,0) VLREPASSE,
             PCMOV.CODDEVOL,
             ------------------------------------------------------
             CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
             ELSE
                0
             END VLACRESCIMO ,
             ------------------------------------------------------
             PCMOV.PERCIVA,
             NVL(PCMOV.PERCIPI,0) PERCIPI,
             NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
             PCMOV.PUNITCONT,
             NVL(PCMOV.PERCBASERED,0) PERCBASERED,
             PCNFSAID.CODCOB,
             PCNFSAID.CODPLPAG,
             PCNFSAID.NUMREGIAO,
             PCNFSAID.CODFORNECFRETE,
             PCMOV.PERCFRETE,
             NVL(PCMOV.VLPIS,0) AS VLPIS,
             NVL(PCMOV.PERPIS,0) AS PERPIS,
             NVL(PCMOV.VLCOFINS,0) AS VLCOFINS,
             NVL(PCMOV.PERCOFINS,0) AS PERCOFINS,
             NVL(PCMOV.VLFRETE,0) AS VLFRETE,
             NVL(PCMOV.VLFRETE_RATEIO,0) AS VLFRETE_RATEIO,
             NVL(PCMOV.PERCST,0) AS PERCST,
             NVL(PCMOV.ALIQICMS1,0) AS ALIQICMS1,
             NVL(PCMOV.ALIQICMS2,0) AS ALIQICMS2,
             NVL(PCMOV.CUSTOCONT,0) AS CUSTOCONT,
             NVL(PCMOV.CUSTOULTENT,0) AS CUSTOULTENT,
             NVL(PCMOV.CUSTOFIN,0) AS CUSTOFIN,
             NVL(PCMOV.CUSTOREAL,0) AS CUSTOREAL,
             NVL(PCMOV.VLOUTROS,0) AS VLOUTROS,
             PCMOV.BRINDE,
             NVL(PCMOV.VLOUTRASDESP,0) AS VLOUTRASDESP,
             PCMOV.CODOPER,
             PCPEDC.CODCLIRECEBEDOR,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  AS QUANTIDADE,
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))   AS VALORUNITARIO
            ,         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA
            ,(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
            ,(         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  * (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ) )  VALOR_TOTAL
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
            ,1 TIPOSELECT
            ,PCPEDC.ORIGEMPED
            ,PCPEDC.NUMPEDRCA
            ,PCPEDC.NUMPEDMKTPLACE
            ,PCPEDC.NUMPEDWEB
    FROM PCNFSAID
        ,PCNFCAN
        ,PCMOV
        ,PCPRODUT
        ,PCFORNEC
        ,PCPEDC
    WHERE PCNFSAID.NUMTRANSVENDA = PCMOV.NUMTRANSVENDA
      AND PCNFSAID.NUMNOTA = PCMOV.NUMNOTA
      AND PCNFSAID.ESPECIE <> 'NP'
      AND PCMOV.CODOPER IN ('S','SM','SB')
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8,7)
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND (PCMOV.QT > 0 OR PCMOV.QTCONT > 0)
      AND (TRUNC(NVL(PCNFSAID.DTCANCEL,TO_DATE('01/01/1900','DD/MM/YYYY'))) <> PCNFSAID.DTSAIDA)
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND PCNFCAN.NUMTRANSVENDA = PCNFSAID.NUMTRANSVENDA
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCNFSAID.CODFILIAL = PCMOV.CODFILIAL
      AND PCNFSAID.DTCANCEL IS NOT NULL
      AND PCNFCAN.DATACANC  BETWEEN :historyStart AND :endDate
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
    -----------------------------------------------------------
           ) VIEWS
     WHERE PCFILIAL.CODIGO = VIEWS.CODFILIALNF
       AND CLI.CODCLI = VIEWS.CODCLI
       AND PCPRACA.CODPRACA = CLI.CODPRACA
       AND CLI.CODCIDADE = PCCIDADE.CODCIDADE(+)
    -------------------------------------------------------------
    UNION
    -------------------------------------------------------------
    SELECT DISTINCT
           'D' TIPOREG
          ,NVL(:branchDocument,'0') AS CGC
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS IDCLI
          ,CLI.CLIENTE
          ,(CLI.ENDERENT||', '||NVL(CLI.NUMEROENT,'S/N')) AS ENDERENT
          ,CLI.BAIRROENT
          ,(SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),1,5)||'-'||SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),6,3)) AS CEPENT
          ,NVL(PCCIDADE.NOMECIDADE,CLI.MUNICENT) AS MUNICENT
          ,CLI.ESTENT
          ,(SELECT PCCONTATO.NOMECONTATO
              FROM PCCONTATO
             WHERE PCCONTATO.CODCLI = VIEWS.CODCLI
               AND ROWNUM = 1) NOMERESPONSAVEL
          ,CLI.TELENT
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS CNPJCLI
          ,NVL(PCPRACA.ROTA,VIEWS.CODUSUR) AS ROTA
          ,'' FILLER
          ,CLI.CODATV1 AS CODATIV
          ,0 AS REPRSENTATIVIDADE
          ,CLI.TIPOFJ
      FROM PCFILIAL
          ,PCCLIENT CLI
          ,PCPRACA
          ,PCCIDADE
          ,(
    -------------------------------------------------------------
    SELECT PCFORNEC.CODFORNEC,
           PCFORNEC.FORNECEDOR,
           CASE WHEN  PCNFSAID.CONDVENDA IN (5,6,11,12) OR NVL(PCESTCOM.VLDEVOLUCAO,0) = 0 THEN 'DB' ELSE 'D' END TIPO,
           PCNFENT.CHAVENFE,
           PCNFSAID.TIPOVENDA,
           PCNFENT.TIPODESCARGA,
           PCNFENT.CODFILIAL,
           PCNFENT.CODFILIALNF,
           PCMOV.CODFILIALRETIRA,
           PCNFENT.DTENT,
           PCNFENT.DTEMISSAO,
           PCNFENT.CODDEVOL,
           PCNFENT.CODFORNEC CODCLI,
           PCNFSAID.CODPLPAG,
           PCNFSAID.DOCEMISSAO,
           NVL(PCNFENT.GERANFDEVCLI,'N') GERANFDEVCLI,
           PCESTCOM.NUMTRANSVENDA,
           PCESTCOM.NUMTRANSENT,
           PCMOV.NUMTRANSDEV,
           PCNFENT.NUMNOTA,
           PCNFSAID.NUMNOTA NUMNOTASAIDA,
           PCNFSAID.NUMCUPOM,
           (SELECT PCPLPAG.TIPOPRAZO FROM PCPLPAG WHERE PCPLPAG.CODPLPAG = PCNFSAID.CODPLPAG) TIPOPRAZO,
           PCNFENT.SERIE,
           NVL(PCNFENT.TIPOFRETECIFFOB,'C') TIPOFRETE,
           PCPRODUT.CODPROD,
           PCPRODUT.CODCATEGORIA,
           PCPRODUT.CODSUBCATEGORIA,
           PCPRODUT.CODPRODPRINC,
           NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
           PCPRODUT.EMBALAGEM,
           PCMOV.NUMSEQ,
           PCMOV.CODFISCAL,
           PCPRODUT.DESCRICAO,
           PCPRODUT.CODMARCA,
           PCPRODUT.CODEPTO,
           PCPRODUT.CODSEC,
           ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTUNITFATOR,
           NVL(PCMOV.VLPIS,0) VLPIS,
           NVL(PCMOV.VLCOFINS,0) VLCOFINS,
           PCPRODUT.UNIDADE,
           PCPRODUT.GTINCODAUXILIAR,
           PCPRODUT.CODAUXILIAR,
           PCPRODUT.CODFAB,
           PCPRODUT.GTINCODAUXILIAR2,
           PCPRODUT.CODAUXILIAR2,
           --------------------------------------------------------
           NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
             TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
           --------------------------------------------------------
           PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
           PCPRODUT.CODFORNEC FORNECEDORPRODUTO,
           PCPRODUT.TIPOMERC,
           PCPRODUT.SITTRIBUT,
           PCPRODUT.IMPORTADO,
           (DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTDEVOLUCAO,
           DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PUNITCONT,0), NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLUNITARIO,
           (CASE WHEN ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN 0 ELSE 1 END) *
           (DECODE(PCESTCOM.VLDEVOLUCAO, 0, 0, DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) *
              NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, DECODE(NVL(PCMOV.PUNIT,0),0,PCMOV.PUNITCONT,PCMOV.PUNIT)), 0)) VLDEVOLUCAO,
           DECODE(PCNFSAID.CONDVENDA,
                   5,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   6,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   11,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   12,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   14,
                     CASE WHEN (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN
                         DECODE(NVL(PCMOV.PUNIT,0), 0, PCMOV.PTABELA, PCMOV.PUNIT)
                     ELSE
                         0
                     END,
                   0) VLBONIFIC,
           (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                  DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
            ELSE
                  0
           END) QTBONIFIC,
           (DECODE(PCESTCOM.VLDEVOLUCAO, 0, 0, DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) *
              NVL(PCMOV.CUSTOFIN, 0)) VLCMVDEVOL,
           (NVL(PCPRODUT.VOLUME, 0) * DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) LITRAGEM,
           (NVL(PCPRODUT.PESOBRUTO, 0) * DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) TOTPESO,
           (NVL(PCPRODUT.PESOLIQ, 0) * DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) TOTPESOLIQ,
           PCNFENT.CODUSURDEVOL CODUSUR,
           PCNFENT.DTENT DTDEVOLUCAO,
           PCMOV.PTABELA,
           NVL(DECODE(PCMOV.PUNITCONT, 0, PCMOV.PUNIT, PCMOV.PUNITCONT), 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
           PCMOV.BASEICMS,
           NVL(PCMOV.PERCICM,0) PERCICM,
           NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
           PCMOV.DTCANCEL DTCANCELAMENTO,
           NVL(PCNFSAID.CONDVENDA,0) CONDVENDA,
           PCMOV.NUMLOTE,
           NVL(PCMOV.PERCBASERED,0) PERCBASERED,
           NVL(PCMOV.PERCST,0) PERCST,
           NVL(PCMOV.ALIQICMS1,0) ALIQICMS1,
           NVL(PCMOV.ALIQICMS2,0) ALIQICMS2,
           NVL(PCMOV.VLOUTRASDESP,0) VLOUTRASDESP,
           NVL(PCMOV.CUSTOFIN, 0) CUSTOFIN,
           NVL(PCMOV.CUSTOULTENT, 0) CUSTOULTENT,
           PCNFENT.CODFORNECFRETE,
           PCNFENT.DTSAIDA,
           PCNFSAID.DTSAIDA DTSAIDASAIDA,
           PCNFSAID.PRAZOMEDIO,
           PCNFSAID.CODCOB,
           NVL(PCNFENT.VLTOTAL,0) VLTOTAL,
           (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
           DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
           NVL(PCMOV.VLOUTROS,0) VLOUTROS,
           PCMOV.BRINDE,
           PCMOV.CODOPER,
           NVL(PCMOV.PERPIS,0) PERPIS,
           NVL(PCMOV.PERCOFINS,0) PERCOFINS,
           NVL(PCMOV.PERCIPI,0) PERCIPI,
           NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
           PCNFENT.ROTINALANC,
           CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                               DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                               DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                               DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                               DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
           ELSE
                    0
           END VLACRESCIMO,
           NVL(PCMOV.PERCDESC,0) PERCDESC,
           NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
           DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA,
     (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
          ,4 TIPOSELECT
          ,PCPEDC.ORIGEMPED
          ,PCPEDC.NUMPEDRCA
          ,PCPEDC.NUMPEDMKTPLACE
          ,PCPEDC.NUMPEDWEB
      FROM PCNFENT
          ,PCMOV
          ,PCPRODUT
          ,PCFORNEC
          ,PCESTCOM
          ,PCNFSAID
          ,PCPEDC
    WHERE PCNFENT.NUMTRANSENT = PCMOV.NUMTRANSENT
      AND PCNFENT.NUMNOTA = PCMOV.NUMNOTA
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND PCESTCOM.NUMTRANSENT = PCNFENT.NUMTRANSENT
      AND NVL(PCESTCOM.NUMTRANSVENDA,0) > 0
      AND PCESTCOM.NUMTRANSVENDA = PCNFSAID.NUMTRANSVENDA
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8)
      AND PCNFENT.ESPECIE = 'NF'
      AND PCNFSAID.DTDENEGADA IS NULL
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND PCNFENT.TIPODESCARGA IN ('6','8','T','C')
      AND PCNFENT.CODFISCAL IN (131,132,231,232,199,299)
      AND PCMOV.DTCANCEL IS NULL
      AND PCMOV.CODOPER = 'ED'
      AND NVL(PCNFENT.OBS,'XX') <> 'NF CANCELADA'
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCMOV.DTMOV    BETWEEN :historyStart AND :endDate
      AND PCNFENT.DTENT  BETWEEN :historyStart AND :endDate
    -------------------------------------------------------------
           ) VIEWS
     WHERE PCFILIAL.CODIGO = VIEWS.CODFILIALNF
       AND CLI.CODCLI = VIEWS.CODCLI
       AND PCPRACA.CODPRACA = CLI.CODPRACA
       AND CLI.CODCIDADE = PCCIDADE.CODCIDADE(+)
    -------------------------------------------------------------
     UNION
    -------------------------------------------------------------
    SELECT DISTINCT
           'D' TIPOREG
          ,NVL(:branchDocument,'0') AS CGC
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS IDCLI
          ,CLI.CLIENTE
          ,(CLI.ENDERENT||', '||NVL(CLI.NUMEROENT,'S/N')) AS ENDERENT
          ,CLI.BAIRROENT
          ,(SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),1,5)||'-'||SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),6,3)) AS CEPENT
          ,NVL(PCCIDADE.NOMECIDADE,CLI.MUNICENT) AS MUNICENT
          ,CLI.ESTENT
          ,(SELECT PCCONTATO.NOMECONTATO
            FROM PCCONTATO
            WHERE PCCONTATO.CODCLI = VIEWS.CODCLI
              AND ROWNUM = 1) NOMERESPONSAVEL
          ,CLI.TELENT
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS CNPJCLI
          ,NVL(PCPRACA.ROTA,VIEWS.CODUSUR) AS ROTA
          ,'' FILLER
          ,CLI.CODATV1 AS CODATIV
          ,0 AS REPRSENTATIVIDADE
          ,CLI.TIPOFJ
      FROM PCFILIAL
          ,PCCLIENT CLI
          ,PCPRACA
          ,PCCIDADE
          ,(
    -------------------------------------------------------------
    -------------------------------------------------------------
    --Vendas faturadas
      SELECT PCNFSAID.NUMTRANSVENDA,
             PCNFSAID.CODFILIAL,
             PCNFSAID.CODFILIALNF,
             PCMOV.CODFILIALRETIRA,
             PCNFSAID.CHAVENFE,
             PCNFSAID.TIPOVENDA,
             PCNFSAID.NUMCUPOM,
             PCNFSAID.NUMNOTA,
             PCNFSAID.NUMPED,
             PCNFSAID.SERIE,
             PCNFSAID.CONDVENDA,
             PCNFSAID.DTSAIDA,
             PCNFSAID.DTENTREGA,
             PCNFSAID.DTHORASAIDA,
             PCNFSAID.DOCEMISSAO,
             PCNFSAID.CAIXA,
             1 TIPO_MOV_VENDA_VIEW, --Vendas faturadas usando filtro de PCNFSAID.DTSAIDA
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN 'S' ELSE 'N' END BONIFICADO,
             TRUNC(PCNFSAID.DTCANCEL) DTCANCELAMENTO,
             NVL(PCNFSAID.TIPOFRETE,'C') TIPOFRETE,
             PCNFSAID.PRAZOMEDIO,
             CASE WHEN NVL(PCNFSAID.CODCLI,0) = 0 THEN NVL(PCMOV.CODCLI,0) ELSE NVL(PCNFSAID.CODCLI,0) END CODCLI,
             ------------------------------------------------------
             CASE WHEN (PCMOV.CODOPER = 'SB')
                 OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT'))
             THEN
                    'B'
                WHEN (PCMOV.CODOPER = 'SR') THEN
                    'SR'
             ELSE
                    'V'
             END TIPO,
             ------------------------------------------------------
             PCFORNEC.CODFORNEC,
             PCFORNEC.FORNECEDOR,
             CASE WHEN NVL(PCNFSAID.CODUSUR,0) = 0 THEN NVL(PCMOV.CODUSUR,0) ELSE NVL(PCNFSAID.CODUSUR,0) END CODUSUR,
             PCNFSAID.CODSUPERVISOR,
             PCPRODUT.CODMARCA,
             PCPRODUT.CODEPTO,
             PCPRODUT.CODSEC,
             PCPRODUT.CODCATEGORIA,
             PCPRODUT.CODSUBCATEGORIA,
             PCPRODUT.TIPOMERC,
             PCPRODUT.IMPORTADO,
             ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) AS QTUNITFATOR,
             PCPRODUT.CUSTOREPTAB,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0)) LITRAGEM,
             PCMOV.CODPROD,
             PCPRODUT.CODPRODPRINC,
             PCMOV.NUMSEQ,
             PCMOV.IVA,
             PCMOV.PAUTA,
             PCPRODUT.DESCRICAO,
             PCPRODUT.EMBALAGEM,
             NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
             PCPRODUT.UNIDADE,
             PCPRODUT.UNIDADEMASTER,
             PCPRODUT.CODFAB,
             PCPRODUT.GTINCODAUXILIAR,
             PCPRODUT.CODAUXILIAR,
             PCPRODUT.GTINCODAUXILIAR2,
             PCPRODUT.CODAUXILIAR2,
             ------------------------------------------------------
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
                  TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
             --------------------------------------------------------
             PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
             ------------------------------------------------------
             (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDA,
             ------------------------------------------------------
                   ((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               0)) * (NVL(PCMOV.CUSTOFIN, 0))) VLCUSTOFIN,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
                   (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDIDA,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
             ((DECODE(PCMOV.CODOPER,
                    'S',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'SM',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'ST',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    0)) *
             (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT), 0))) VLVENDA,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *
               CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PBONIFIC,0))
                WHEN PCNFSAID.CONDVENDA = 14 AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PUNIT,0))
                 ELSE 0 END VLBONIFIC,
             ------------------------------------------------------
             (CASE WHEN PCNFSAID.CONDVENDA IN (5, 6, 11, 12) OR PCMOV.CODOPER = 'SB' THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
              ELSE
                  0
              END) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTBONIFIC,
             ------------------------------------------------------
             (NVL(PCPRODUT.PESOBRUTO,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESO,
             (NVL(PCPRODUT.PESOLIQ,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESOLIQ,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTVOLUME,
             PCNFSAID.CODCLI QTCLIPOS,
             PCNFSAID.NUMTRANSVENDA QTNUMTRANSVENDA,
                   NVL(PCMOV.PTABELA,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PTABELA,
             NVL(PCMOV.BASEICMS,0) BASEICMS,
             NVL(PCMOV.PERCICM,0) PERCICM,
             (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
             NVL(PCMOV.ICMSRESSARC,0) ICMSRESSARC,
             NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
             DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
             ------------------------------------------------------
             NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                      DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                 ELSE
                      DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                 END, 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
             ------------------------------------------------------
             DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNITCONT,
             ------------------------------------------------------
             (CASE WHEN PCMOV.CODOPER = 'SR' THEN
                 NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))
              ELSE
                 0
              END) QTSIMPLESREMESSA,
             ------------------------------------------------------
             PCMOV.NUMLOTE,
             PCMOV.CODFISCAL,
             PCPRODUT.SITTRIBUT,
             PCMOV.SITTRIBUT SITTRIBUTVENDA,
             NVL(PCMOV.BASEICST,0) BASEICST,
             (NVL(PCMOV.QTCONT,0) * NVL(PCMOV.BASEICMS,0)) VLBASE,
             (PCMOV.QTCONT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTCONT,
             (PCMOV.QT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QT,
             PCNFSAID.VLTOTGER,
             PCNFSAID.VLTOTAL,
             PCNFSAID.VLTABELA,
             NVL(PCMOV.PERCDESC,0) PERCDESC,
             NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
             NVL(PCMOV.VLREPASSE,0) VLREPASSE,
             PCMOV.CODDEVOL,
             ------------------------------------------------------
             CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
             ELSE
                0
             END VLACRESCIMO ,
             ------------------------------------------------------
             PCMOV.PERCIVA,
             NVL(PCMOV.PERCIPI,0) PERCIPI,
             NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
             PCMOV.PUNITCONT,
             NVL(PCMOV.PERCBASERED,0) PERCBASERED,
             PCNFSAID.CODCOB,
             PCNFSAID.CODPLPAG,
             PCNFSAID.NUMREGIAO,
             PCNFSAID.CODFORNECFRETE,
             PCMOV.PERCFRETE,
             NVL(PCMOV.VLPIS,0) AS VLPIS,
             NVL(PCMOV.PERPIS,0) AS PERPIS,
             NVL(PCMOV.VLCOFINS,0) AS VLCOFINS,
             NVL(PCMOV.PERCOFINS,0) AS PERCOFINS,
             NVL(PCMOV.VLFRETE,0) AS VLFRETE,
             NVL(PCMOV.VLFRETE_RATEIO,0) AS VLFRETE_RATEIO,
             NVL(PCMOV.PERCST,0) AS PERCST,
             NVL(PCMOV.ALIQICMS1,0) AS ALIQICMS1,
             NVL(PCMOV.ALIQICMS2,0) AS ALIQICMS2,
             NVL(PCMOV.CUSTOCONT,0) AS CUSTOCONT,
             NVL(PCMOV.CUSTOULTENT,0) AS CUSTOULTENT,
             NVL(PCMOV.CUSTOFIN,0) AS CUSTOFIN,
             NVL(PCMOV.CUSTOREAL,0) AS CUSTOREAL,
             NVL(PCMOV.VLOUTROS,0) AS VLOUTROS,
             PCMOV.BRINDE,
             NVL(PCMOV.VLOUTRASDESP,0) AS VLOUTRASDESP,
             PCMOV.CODOPER,
             PCPEDC.CODCLIRECEBEDOR,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  AS QUANTIDADE,
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))   AS VALORUNITARIO
            ,         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA
            ,(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
            ,(         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  * (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ) )  VALOR_TOTAL
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
            ,1 TIPOSELECT
            ,PCPEDC.ORIGEMPED
            ,PCPEDC.NUMPEDRCA
            ,PCPEDC.NUMPEDMKTPLACE
            ,PCPEDC.NUMPEDWEB
    FROM PCNFSAID
        ,PCMOV
        ,PCPRODUT
        ,PCFORNEC
        ,PCPEDC
    WHERE PCNFSAID.NUMTRANSVENDA = PCMOV.NUMTRANSVENDA
      AND PCNFSAID.NUMNOTA = PCMOV.NUMNOTA
      AND PCNFSAID.ESPECIE <> 'NP'
      AND PCMOV.CODOPER IN ('S','SM','SB')
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8,7)
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND (PCMOV.QT > 0 OR PCMOV.QTCONT > 0)
      AND (TRUNC(NVL(PCNFSAID.DTCANCEL,TO_DATE('01/01/1900','DD/MM/YYYY'))) <> PCNFSAID.DTSAIDA)
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCNFSAID.CODFILIAL = PCMOV.CODFILIAL
      AND PCNFSAID.DTSAIDA  BETWEEN :startDate AND :endDate
      AND PCMOV.DTMOV  BETWEEN :startDate AND :endDate
      AND PCNFSAID.DTCANCEL IS NULL
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
    -----------------------------------------------------------
    UNION ALL
    -----------------------------------------------------------
    --Vendas faturadas que estão canceladas
      SELECT PCNFSAID.NUMTRANSVENDA,
             PCNFSAID.CODFILIAL,
             PCNFSAID.CODFILIALNF,
             PCMOV.CODFILIALRETIRA,
             PCNFSAID.CHAVENFE,
             PCNFSAID.TIPOVENDA,
             PCNFSAID.NUMCUPOM,
             PCNFSAID.NUMNOTA,
             PCNFSAID.NUMPED,
             PCNFSAID.SERIE,
             PCNFSAID.CONDVENDA,
             PCNFSAID.DTSAIDA,
             PCNFSAID.DTENTREGA,
             PCNFSAID.DTHORASAIDA,
             PCNFSAID.DOCEMISSAO,
             PCNFSAID.CAIXA,
             2 TIPO_MOV_VENDA_VIEW, --Vendas canceladas usando filtro de PCNFSAID.DTSAIDA
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN 'S' ELSE 'N' END BONIFICADO,
             TRUNC(NVL(PCNFCAN.DATACANC,PCNFSAID.DTCANCEL)) DTCANCELAMENTO,
             NVL(PCNFSAID.TIPOFRETE,'C') TIPOFRETE,
             PCNFSAID.PRAZOMEDIO,
             CASE WHEN NVL(PCNFSAID.CODCLI,0) = 0 THEN NVL(PCMOV.CODCLI,0) ELSE NVL(PCNFSAID.CODCLI,0) END CODCLI,
             ------------------------------------------------------
             CASE WHEN (PCMOV.CODOPER = 'SB')
                 OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT'))
             THEN
                    'B'
                WHEN (PCMOV.CODOPER = 'SR') THEN
                    'SR'
             ELSE
                    'V'
             END TIPO,
             ------------------------------------------------------
             PCFORNEC.CODFORNEC,
             PCFORNEC.FORNECEDOR,
             CASE WHEN NVL(PCNFSAID.CODUSUR,0) = 0 THEN NVL(PCMOV.CODUSUR,0) ELSE NVL(PCNFSAID.CODUSUR,0) END CODUSUR,
             PCNFSAID.CODSUPERVISOR,
             PCPRODUT.CODMARCA,
             PCPRODUT.CODEPTO,
             PCPRODUT.CODSEC,
             PCPRODUT.CODCATEGORIA,
             PCPRODUT.CODSUBCATEGORIA,
             PCPRODUT.TIPOMERC,
             PCPRODUT.IMPORTADO,
             ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) AS QTUNITFATOR,
             PCPRODUT.CUSTOREPTAB,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0)) LITRAGEM,
             PCMOV.CODPROD,
             PCPRODUT.CODPRODPRINC,
             PCMOV.NUMSEQ,
             PCMOV.IVA,
             PCMOV.PAUTA,
             PCPRODUT.DESCRICAO,
             PCPRODUT.EMBALAGEM,
             NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
             PCPRODUT.UNIDADE,
             PCPRODUT.UNIDADEMASTER,
             PCPRODUT.CODFAB,
             PCPRODUT.GTINCODAUXILIAR,
             PCPRODUT.CODAUXILIAR,
             PCPRODUT.GTINCODAUXILIAR2,
             PCPRODUT.CODAUXILIAR2,
             ------------------------------------------------------
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
                  TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
             --------------------------------------------------------
             PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
             ------------------------------------------------------
             (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDA,
             ------------------------------------------------------
                   ((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               0)) * (NVL(PCMOV.CUSTOFIN, 0))) VLCUSTOFIN,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
                   (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDIDA,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
             ((DECODE(PCMOV.CODOPER,
                    'S',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'SM',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'ST',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    0)) *
             (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT), 0))) VLVENDA,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *
               CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PBONIFIC,0))
                WHEN PCNFSAID.CONDVENDA = 14 AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PUNIT,0))
                 ELSE 0 END VLBONIFIC,
             ------------------------------------------------------
             (CASE WHEN PCNFSAID.CONDVENDA IN (5, 6, 11, 12) OR PCMOV.CODOPER = 'SB' THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
              ELSE
                  0
              END) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTBONIFIC,
             ------------------------------------------------------
             (NVL(PCPRODUT.PESOBRUTO,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESO,
             (NVL(PCPRODUT.PESOLIQ,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESOLIQ,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTVOLUME,
             PCNFSAID.CODCLI QTCLIPOS,
             PCNFSAID.NUMTRANSVENDA QTNUMTRANSVENDA,
                   NVL(PCMOV.PTABELA,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PTABELA,
             NVL(PCMOV.BASEICMS,0) BASEICMS,
             NVL(PCMOV.PERCICM,0) PERCICM,
             (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
             NVL(PCMOV.ICMSRESSARC,0) ICMSRESSARC,
             NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
             DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
             ------------------------------------------------------
             NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                      DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                 ELSE
                      DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                 END, 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
             ------------------------------------------------------
             DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNITCONT,
             ------------------------------------------------------
             (CASE WHEN PCMOV.CODOPER = 'SR' THEN
                 NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))
              ELSE
                 0
              END) QTSIMPLESREMESSA,
             ------------------------------------------------------
             PCMOV.NUMLOTE,
             PCMOV.CODFISCAL,
             PCPRODUT.SITTRIBUT,
             PCMOV.SITTRIBUT SITTRIBUTVENDA,
             NVL(PCMOV.BASEICST,0) BASEICST,
             (NVL(PCMOV.QTCONT,0) * NVL(PCMOV.BASEICMS,0)) VLBASE,
             (PCMOV.QTCONT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTCONT,
             (PCMOV.QT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QT,
             PCNFSAID.VLTOTGER,
             PCNFSAID.VLTOTAL,
             PCNFSAID.VLTABELA,
             NVL(PCMOV.PERCDESC,0) PERCDESC,
             NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
             NVL(PCMOV.VLREPASSE,0) VLREPASSE,
             PCMOV.CODDEVOL,
             ------------------------------------------------------
             CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
             ELSE
                0
             END VLACRESCIMO ,
             ------------------------------------------------------
             PCMOV.PERCIVA,
             NVL(PCMOV.PERCIPI,0) PERCIPI,
             NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
             PCMOV.PUNITCONT,
             NVL(PCMOV.PERCBASERED,0) PERCBASERED,
             PCNFSAID.CODCOB,
             PCNFSAID.CODPLPAG,
             PCNFSAID.NUMREGIAO,
             PCNFSAID.CODFORNECFRETE,
             PCMOV.PERCFRETE,
             NVL(PCMOV.VLPIS,0) AS VLPIS,
             NVL(PCMOV.PERPIS,0) AS PERPIS,
             NVL(PCMOV.VLCOFINS,0) AS VLCOFINS,
             NVL(PCMOV.PERCOFINS,0) AS PERCOFINS,
             NVL(PCMOV.VLFRETE,0) AS VLFRETE,
             NVL(PCMOV.VLFRETE_RATEIO,0) AS VLFRETE_RATEIO,
             NVL(PCMOV.PERCST,0) AS PERCST,
             NVL(PCMOV.ALIQICMS1,0) AS ALIQICMS1,
             NVL(PCMOV.ALIQICMS2,0) AS ALIQICMS2,
             NVL(PCMOV.CUSTOCONT,0) AS CUSTOCONT,
             NVL(PCMOV.CUSTOULTENT,0) AS CUSTOULTENT,
             NVL(PCMOV.CUSTOFIN,0) AS CUSTOFIN,
             NVL(PCMOV.CUSTOREAL,0) AS CUSTOREAL,
             NVL(PCMOV.VLOUTROS,0) AS VLOUTROS,
             PCMOV.BRINDE,
             NVL(PCMOV.VLOUTRASDESP,0) AS VLOUTRASDESP,
             PCMOV.CODOPER,
             PCPEDC.CODCLIRECEBEDOR,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  AS QUANTIDADE,
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))   AS VALORUNITARIO
            ,         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA
            ,(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
            ,(         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  * (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ) )  VALOR_TOTAL
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
            ,1 TIPOSELECT
            ,PCPEDC.ORIGEMPED
            ,PCPEDC.NUMPEDRCA
            ,PCPEDC.NUMPEDMKTPLACE
            ,PCPEDC.NUMPEDWEB
    FROM PCNFSAID
        ,PCNFCAN
        ,PCMOV
        ,PCPRODUT
        ,PCFORNEC
        ,PCPEDC
    WHERE PCNFSAID.NUMTRANSVENDA = PCMOV.NUMTRANSVENDA
      AND PCNFSAID.NUMNOTA = PCMOV.NUMNOTA
      AND PCNFSAID.ESPECIE <> 'NP'
      AND PCMOV.CODOPER IN ('S','SM','SB')
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8,7)
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND (PCMOV.QT > 0 OR PCMOV.QTCONT > 0)
      AND (TRUNC(NVL(PCNFSAID.DTCANCEL,TO_DATE('01/01/1900','DD/MM/YYYY'))) <> PCNFSAID.DTSAIDA)
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND PCNFCAN.NUMTRANSVENDA = PCNFSAID.NUMTRANSVENDA
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCNFSAID.CODFILIAL = PCMOV.CODFILIAL
      AND PCNFSAID.DTSAIDA  BETWEEN :startDate AND :endDate
      AND PCMOV.DTMOV  BETWEEN :startDate AND :endDate
      AND PCNFSAID.DTCANCEL IS NOT NULL
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
    -----------------------------------------------------------
    UNION ALL
    -----------------------------------------------------------
    --Vendas canceladas
      SELECT PCNFSAID.NUMTRANSVENDA,
             PCNFSAID.CODFILIAL,
             PCNFSAID.CODFILIALNF,
             PCMOV.CODFILIALRETIRA,
             PCNFSAID.CHAVENFE,
             PCNFSAID.TIPOVENDA,
             PCNFSAID.NUMCUPOM,
             PCNFSAID.NUMNOTA,
             PCNFSAID.NUMPED,
             PCNFSAID.SERIE,
             PCNFSAID.CONDVENDA,
             PCNFSAID.DTSAIDA,
             PCNFSAID.DTENTREGA,
             PCNFSAID.DTHORASAIDA,
             PCNFSAID.DOCEMISSAO,
             PCNFSAID.CAIXA,
             3 TIPO_MOV_VENDA_VIEW, --Vendas canceladas usando filtro de PCNFCAN.DATACANC
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN 'S' ELSE 'N' END BONIFICADO,
             TRUNC(NVL(PCNFCAN.DATACANC,PCNFSAID.DTCANCEL)) DTCANCELAMENTO,
             NVL(PCNFSAID.TIPOFRETE,'C') TIPOFRETE,
             PCNFSAID.PRAZOMEDIO,
             CASE WHEN NVL(PCNFSAID.CODCLI,0) = 0 THEN NVL(PCMOV.CODCLI,0) ELSE NVL(PCNFSAID.CODCLI,0) END CODCLI,
             ------------------------------------------------------
             CASE WHEN (PCMOV.CODOPER = 'SB')
                 OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT'))
             THEN
                    'CB'
                WHEN (PCMOV.CODOPER = 'SR') THEN
                    'CSR'
             ELSE
                    'C'
             END TIPO,
             ------------------------------------------------------
             PCFORNEC.CODFORNEC,
             PCFORNEC.FORNECEDOR,
             CASE WHEN NVL(PCNFSAID.CODUSUR,0) = 0 THEN NVL(PCMOV.CODUSUR,0) ELSE NVL(PCNFSAID.CODUSUR,0) END CODUSUR,
             PCNFSAID.CODSUPERVISOR,
             PCPRODUT.CODMARCA,
             PCPRODUT.CODEPTO,
             PCPRODUT.CODSEC,
             PCPRODUT.CODCATEGORIA,
             PCPRODUT.CODSUBCATEGORIA,
             PCPRODUT.TIPOMERC,
             PCPRODUT.IMPORTADO,
             ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) AS QTUNITFATOR,
             PCPRODUT.CUSTOREPTAB,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0)) LITRAGEM,
             PCMOV.CODPROD,
             PCPRODUT.CODPRODPRINC,
             PCMOV.NUMSEQ,
             PCMOV.IVA,
             PCMOV.PAUTA,
             PCPRODUT.DESCRICAO,
             PCPRODUT.EMBALAGEM,
             NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
             PCPRODUT.UNIDADE,
             PCPRODUT.UNIDADEMASTER,
             PCPRODUT.CODFAB,
             PCPRODUT.GTINCODAUXILIAR,
             PCPRODUT.CODAUXILIAR,
             PCPRODUT.GTINCODAUXILIAR2,
             PCPRODUT.CODAUXILIAR2,
             ------------------------------------------------------
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
                  TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
             --------------------------------------------------------
             PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
             ------------------------------------------------------
             (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDA,
             ------------------------------------------------------
                   ((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               'SB',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           PCMOV.QT),
                                    0)),
                               0)) * (NVL(PCMOV.CUSTOFIN, 0))) VLCUSTOFIN,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
                   (((DECODE(PCMOV.CODOPER,
                               'S',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'ST',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               'SM',
                               (NVL(DECODE(PCNFSAID.CONDVENDA,
                                           7,
                                           PCMOV.QTCONT,
                                           DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)),
                                    0)),
                               0)))) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTVENDIDA,
             ------------------------------------------------------
                 (CASE WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                       0
                  ELSE
                       1
                  END) *
             ((DECODE(PCMOV.CODOPER,
                    'S',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'SM',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    'ST',
                    (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.QTCONT, PCMOV.QT),
                         0)),
                    0)) *
             (NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT), 0))) VLVENDA,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *
               CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PBONIFIC,0))
                WHEN PCNFSAID.CONDVENDA = 14 AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PTABELA,0), NVL(PCMOV.PUNIT,0))
                 ELSE 0 END VLBONIFIC,
             ------------------------------------------------------
             (CASE WHEN PCNFSAID.CONDVENDA IN (5, 6, 11, 12) OR PCMOV.CODOPER = 'SB' THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
              ELSE
                  0
              END) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTBONIFIC,
             ------------------------------------------------------
             (NVL(PCPRODUT.PESOBRUTO,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESO,
             (NVL(PCPRODUT.PESOLIQ,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTPESOLIQ,
             (NVL(PCPRODUT.VOLUME,0) * NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) TOTVOLUME,
             PCNFSAID.CODCLI QTCLIPOS,
             PCNFSAID.NUMTRANSVENDA QTNUMTRANSVENDA,
                   NVL(PCMOV.PTABELA,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PTABELA,
             NVL(PCMOV.BASEICMS,0) BASEICMS,
             NVL(PCMOV.PERCICM,0) PERCICM,
             (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
             NVL(PCMOV.ICMSRESSARC,0) ICMSRESSARC,
             NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
             DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
             ------------------------------------------------------
             NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                      DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                 ELSE
                      DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                 END, 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
             ------------------------------------------------------
             DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNITCONT,
             ------------------------------------------------------
             (CASE WHEN PCMOV.CODOPER = 'SR' THEN
                 NVL(PCMOV.QT,0) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))
              ELSE
                 0
              END) QTSIMPLESREMESSA,
             ------------------------------------------------------
             PCMOV.NUMLOTE,
             PCMOV.CODFISCAL,
             PCPRODUT.SITTRIBUT,
             PCMOV.SITTRIBUT SITTRIBUTVENDA,
             NVL(PCMOV.BASEICST,0) BASEICST,
             (NVL(PCMOV.QTCONT,0) * NVL(PCMOV.BASEICMS,0)) VLBASE,
             (PCMOV.QTCONT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTCONT,
             (PCMOV.QT *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QT,
             PCNFSAID.VLTOTGER,
             PCNFSAID.VLTOTAL,
             PCNFSAID.VLTABELA,
             NVL(PCMOV.PERCDESC,0) PERCDESC,
             NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
             NVL(PCMOV.VLREPASSE,0) VLREPASSE,
             PCMOV.CODDEVOL,
             ------------------------------------------------------
             CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                                DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                                DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
             ELSE
                0
             END VLACRESCIMO ,
             ------------------------------------------------------
             PCMOV.PERCIVA,
             NVL(PCMOV.PERCIPI,0) PERCIPI,
             NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
             PCMOV.PUNITCONT,
             NVL(PCMOV.PERCBASERED,0) PERCBASERED,
             PCNFSAID.CODCOB,
             PCNFSAID.CODPLPAG,
             PCNFSAID.NUMREGIAO,
             PCNFSAID.CODFORNECFRETE,
             PCMOV.PERCFRETE,
             NVL(PCMOV.VLPIS,0) AS VLPIS,
             NVL(PCMOV.PERPIS,0) AS PERPIS,
             NVL(PCMOV.VLCOFINS,0) AS VLCOFINS,
             NVL(PCMOV.PERCOFINS,0) AS PERCOFINS,
             NVL(PCMOV.VLFRETE,0) AS VLFRETE,
             NVL(PCMOV.VLFRETE_RATEIO,0) AS VLFRETE_RATEIO,
             NVL(PCMOV.PERCST,0) AS PERCST,
             NVL(PCMOV.ALIQICMS1,0) AS ALIQICMS1,
             NVL(PCMOV.ALIQICMS2,0) AS ALIQICMS2,
             NVL(PCMOV.CUSTOCONT,0) AS CUSTOCONT,
             NVL(PCMOV.CUSTOULTENT,0) AS CUSTOULTENT,
             NVL(PCMOV.CUSTOFIN,0) AS CUSTOFIN,
             NVL(PCMOV.CUSTOREAL,0) AS CUSTOREAL,
             NVL(PCMOV.VLOUTROS,0) AS VLOUTROS,
             PCMOV.BRINDE,
             NVL(PCMOV.VLOUTRASDESP,0) AS VLOUTRASDESP,
             PCMOV.CODOPER,
             PCPEDC.CODCLIRECEBEDOR,
             DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  AS QUANTIDADE,
             CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR PCMOV.CODOPER = 'SB' THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))   AS VALORUNITARIO
            ,         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA
            ,(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
            ,(         CASE WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.QTCONT,0) > 0 THEN NVL(PCMOV.QTCONT,0) ELSE NVL(PCMOV.QT,0) END          ELSE CASE WHEN NVL(PCMOV.QT,0) > 0 THEN NVL(PCMOV.QT,0) ELSE NVL(PCMOV.QTCONT,0) END END  *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  * (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) OR PCMOV.CODOPER = 'SB'  THEN CASE WHEN NVL(PCMOV.PBONIFIC,0) > 0 THEN NVL(PCMOV.PBONIFIC,0) ELSE NVL(PCMOV.PTABELA,0) END       WHEN PCNFSAID.CONDVENDA = 7 THEN CASE WHEN NVL(PCMOV.PUNITCONT,0) > 0 THEN NVL(PCMOV.PUNITCONT,0) ELSE NVL(PCMOV.PUNIT,0) END       ELSE CASE WHEN NVL(PCMOV.PUNIT,0) > 0 THEN NVL(PCMOV.PUNIT,0) ELSE NVL(PCMOV.PUNITCONT,0) END END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ) )  VALOR_TOTAL
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
            ,1 TIPOSELECT
            ,PCPEDC.ORIGEMPED
            ,PCPEDC.NUMPEDRCA
            ,PCPEDC.NUMPEDMKTPLACE
            ,PCPEDC.NUMPEDWEB
    FROM PCNFSAID
        ,PCNFCAN
        ,PCMOV
        ,PCPRODUT
        ,PCFORNEC
        ,PCPEDC
    WHERE PCNFSAID.NUMTRANSVENDA = PCMOV.NUMTRANSVENDA
      AND PCNFSAID.NUMNOTA = PCMOV.NUMNOTA
      AND PCNFSAID.ESPECIE <> 'NP'
      AND PCMOV.CODOPER IN ('S','SM','SB')
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8,7)
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND (PCMOV.QT > 0 OR PCMOV.QTCONT > 0)
      AND (TRUNC(NVL(PCNFSAID.DTCANCEL,TO_DATE('01/01/1900','DD/MM/YYYY'))) <> PCNFSAID.DTSAIDA)
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND PCNFCAN.NUMTRANSVENDA = PCNFSAID.NUMTRANSVENDA
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCNFSAID.CODFILIAL = PCMOV.CODFILIAL
      AND PCNFSAID.DTCANCEL IS NOT NULL
      AND PCNFCAN.DATACANC  BETWEEN :startDate AND :endDate
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
    -----------------------------------------------------------
           ) VIEWS
     WHERE PCFILIAL.CODIGO = VIEWS.CODFILIALNF
       AND CLI.CODCLI = VIEWS.CODCLI
       AND PCPRACA.CODPRACA = CLI.CODPRACA
       AND CLI.CODCIDADE = PCCIDADE.CODCIDADE(+)
    -------------------------------------------------------------
    UNION
    -------------------------------------------------------------
    SELECT DISTINCT
           'D' TIPOREG
          ,NVL(:branchDocument,'0') AS CGC
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS IDCLI
          ,CLI.CLIENTE
          ,(CLI.ENDERENT||', '||NVL(CLI.NUMEROENT,'S/N')) AS ENDERENT
          ,CLI.BAIRROENT
          ,(SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),1,5)||'-'||SUBSTR(NVL(TRIM(REPLACE(TRIM(CLI.CEPENT),'-')),'00000000'),6,3)) AS CEPENT
          ,NVL(PCCIDADE.NOMECIDADE,CLI.MUNICENT) AS MUNICENT
          ,CLI.ESTENT
          ,(SELECT PCCONTATO.NOMECONTATO
            FROM PCCONTATO
            WHERE PCCONTATO.CODCLI = VIEWS.CODCLI
              AND ROWNUM = 1) NOMERESPONSAVEL
          ,CLI.TELENT
          ,CASE WHEN VIEWS.CODCLI = '' AND '' IS NOT NULL THEN '00000000001'
           ELSE REPLACE(REPLACE(REPLACE(CLI.CGCENT,'.'),'-'),'/') END AS CNPJCLI
          ,NVL(PCPRACA.ROTA,VIEWS.CODUSUR) AS ROTA
          ,'' FILLER
          ,CLI.CODATV1 AS CODATIV
          ,0 AS REPRSENTATIVIDADE
          ,CLI.TIPOFJ
      FROM PCFILIAL
          ,PCCLIENT CLI
          ,PCPRACA
          ,PCCIDADE
          ,(
    -------------------------------------------------------------
    SELECT PCFORNEC.CODFORNEC,
           PCFORNEC.FORNECEDOR,
           CASE WHEN  PCNFSAID.CONDVENDA IN (5,6,11,12) OR NVL(PCESTCOM.VLDEVOLUCAO,0) = 0 THEN 'DB' ELSE 'D' END TIPO,
           PCNFENT.CHAVENFE,
           PCNFSAID.TIPOVENDA,
           PCNFENT.TIPODESCARGA,
           PCNFENT.CODFILIAL,
           PCNFENT.CODFILIALNF,
           PCMOV.CODFILIALRETIRA,
           PCNFENT.DTENT,
           PCNFENT.DTEMISSAO,
           PCNFENT.CODDEVOL,
           PCNFENT.CODFORNEC CODCLI,
           PCNFSAID.CODPLPAG,
           PCNFSAID.DOCEMISSAO,
           NVL(PCNFENT.GERANFDEVCLI,'N') GERANFDEVCLI,
           PCESTCOM.NUMTRANSVENDA,
           PCESTCOM.NUMTRANSENT,
           PCMOV.NUMTRANSDEV,
           PCNFENT.NUMNOTA,
           PCNFSAID.NUMNOTA NUMNOTASAIDA,
           PCNFSAID.NUMCUPOM,
           (SELECT PCPLPAG.TIPOPRAZO FROM PCPLPAG WHERE PCPLPAG.CODPLPAG = PCNFSAID.CODPLPAG) TIPOPRAZO,
           PCNFENT.SERIE,
           NVL(PCNFENT.TIPOFRETECIFFOB,'C') TIPOFRETE,
           PCPRODUT.CODPROD,
           PCPRODUT.CODCATEGORIA,
           PCPRODUT.CODSUBCATEGORIA,
           PCPRODUT.CODPRODPRINC,
           NVL(PCPRODUT.ESTOQUEPORLOTE,'N') ESTOQUEPORLOTE,
           PCPRODUT.EMBALAGEM,
           PCMOV.NUMSEQ,
           PCMOV.CODFISCAL,
           PCPRODUT.DESCRICAO,
           PCPRODUT.CODMARCA,
           PCPRODUT.CODEPTO,
           PCPRODUT.CODSEC,
           ( TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.')) ) QTUNITFATOR,
           NVL(PCMOV.VLPIS,0) VLPIS,
           NVL(PCMOV.VLCOFINS,0) VLCOFINS,
           PCPRODUT.UNIDADE,
           PCPRODUT.GTINCODAUXILIAR,
           PCPRODUT.CODAUXILIAR,
           PCPRODUT.CODFAB,
           PCPRODUT.GTINCODAUXILIAR2,
           PCPRODUT.CODAUXILIAR2,
           --------------------------------------------------------
           NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1 AND AF.CODFORNEC = PCPRODUT.CODFORNEC),
             TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADOFORNEC,
           --------------------------------------------------------
           PCMOV.CODAUXILIAR CODAUXILIARMOV,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR,PCPRODUT.CODAUXILIAR2))) CODAUXILIARALIENADO ,
             NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 13 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.CODAUXILIAR2,PCPRODUT.CODAUXILIAR))) CODAUXILIAR2ALIENADO ,
           PCPRODUT.CODFORNEC FORNECEDORPRODUTO,
           PCPRODUT.TIPOMERC,
           PCPRODUT.SITTRIBUT,
           PCPRODUT.IMPORTADO,
           (DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QTDEVOLUCAO,
           DECODE(NVL(PCMOV.PUNIT,0), 0, NVL(PCMOV.PUNITCONT,0), NVL(PCMOV.PUNIT,0)) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLUNITARIO,
           (CASE WHEN ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN 0 ELSE 1 END) *
           (DECODE(PCESTCOM.VLDEVOLUCAO, 0, 0, DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) *
              NVL(DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, DECODE(NVL(PCMOV.PUNIT,0),0,PCMOV.PUNITCONT,PCMOV.PUNIT)), 0)) VLDEVOLUCAO,
           DECODE(PCNFSAID.CONDVENDA,
                   5,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   6,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   11,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   12,
                   DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC),
                   14,
                     CASE WHEN (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT') THEN
                         DECODE(NVL(PCMOV.PUNIT,0), 0, PCMOV.PTABELA, PCMOV.PUNIT)
                     ELSE
                         0
                     END,
                   0) VLBONIFIC,
           (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                  DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)
                 WHEN (PCNFSAID.CONDVENDA IN (14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN
                  DECODE( NVL(PCMOV.QT,0), 0, PCMOV.QTCONT, PCMOV.QT )
            ELSE
                  0
           END) QTBONIFIC,
           (DECODE(PCESTCOM.VLDEVOLUCAO, 0, 0, DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) *
              NVL(PCMOV.CUSTOFIN, 0)) VLCMVDEVOL,
           (NVL(PCPRODUT.VOLUME, 0) * DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) LITRAGEM,
           (NVL(PCPRODUT.PESOBRUTO, 0) * DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) TOTPESO,
           (NVL(PCPRODUT.PESOLIQ, 0) * DECODE(NVL(PCMOV.QT,0),0,PCMOV.QTCONT,PCMOV.QT)) TOTPESOLIQ,
           PCNFENT.CODUSURDEVOL CODUSUR,
           PCNFENT.DTENT DTDEVOLUCAO,
           PCMOV.PTABELA,
           NVL(DECODE(PCMOV.PUNITCONT, 0, PCMOV.PUNIT, PCMOV.PUNITCONT), 0) /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  PRECOUNIT,
           PCMOV.BASEICMS,
           NVL(PCMOV.PERCICM,0) PERCICM,
           NVL(PCMOV.ST,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  ST,
           PCMOV.DTCANCEL DTCANCELAMENTO,
           NVL(PCNFSAID.CONDVENDA,0) CONDVENDA,
           PCMOV.NUMLOTE,
           NVL(PCMOV.PERCBASERED,0) PERCBASERED,
           NVL(PCMOV.PERCST,0) PERCST,
           NVL(PCMOV.ALIQICMS1,0) ALIQICMS1,
           NVL(PCMOV.ALIQICMS2,0) ALIQICMS2,
           NVL(PCMOV.VLOUTRASDESP,0) VLOUTRASDESP,
           NVL(PCMOV.CUSTOFIN, 0) CUSTOFIN,
           NVL(PCMOV.CUSTOULTENT, 0) CUSTOULTENT,
           PCNFENT.CODFORNECFRETE,
           PCNFENT.DTSAIDA,
           PCNFSAID.DTSAIDA DTSAIDASAIDA,
           PCNFSAID.PRAZOMEDIO,
           PCNFSAID.CODCOB,
           NVL(PCNFENT.VLTOTAL,0) VLTOTAL,
           (NVL(PCMOV.PERCICM,0) * NVL(PCMOV.BASEICMS,0) / 100) VLICMS,
           DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC) PBONIFIC,
           NVL(PCMOV.VLOUTROS,0) VLOUTROS,
           PCMOV.BRINDE,
           PCMOV.CODOPER,
           NVL(PCMOV.PERPIS,0) PERPIS,
           NVL(PCMOV.PERCOFINS,0) PERCOFINS,
           NVL(PCMOV.PERCIPI,0) PERCIPI,
           NVL(PCMOV.VLIPI,0)  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  VLIPI,
           PCNFENT.ROTINALANC,
           CASE WHEN NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                               DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                               DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0) > 0 THEN
                     NVL(CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) THEN
                               DECODE(PCMOV.PBONIFIC, NULL, PCMOV.PTABELA, PCMOV.PBONIFIC)
                         ELSE
                               DECODE(PCNFSAID.CONDVENDA, 7, PCMOV.PUNITCONT, PCMOV.PUNIT)
                         END, 0) - NVL(PCMOV.PTABELA,0)
           ELSE
                    0
           END VLACRESCIMO,
           NVL(PCMOV.PERCDESC,0) PERCDESC,
           NVL(PCMOV.VLDESCONTO,0) VLDESCONTO,
           DECODE(NVL(PCMOV.QT,0),0,NVL(PCMOV.QTCONT,0),NVL(PCMOV.QT,0)) *  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  QUANTIDADE_MOVIMENTADA,
     (CASE WHEN PCNFSAID.CONDVENDA IN (5,6,11,12) OR ((PCNFSAID.CONDVENDA = 14) AND (PCNFSAID.CODCOB = 'BNF' OR PCNFSAID.CODCOB = 'BNFT')) THEN DECODE(NVL(PCMOV.PBONIFIC,0),0,NVL(PCMOV.PTABELA,0),NVL(PCMOV.PBONIFIC,0)) ELSE DECODE(NVL(PCMOV.PUNIT,0),0,NVL(PCMOV.PUNITCONT,0),NVL(PCMOV.PUNIT,0)) END  /  TO_NUMBER(REPLACE((NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),TO_CHAR(NVL(PCPRODUT.QTUNIT,1)))),',','.'))  )  VALOR_UNITARIO
          ,TO_NUMBER(REPLACE(NVL((SELECT AF.ALIENACAO FROM PCALIENAFORNEC AF WHERE AF.CATEGORIA = 14 AND AF.REFWINTHOR = TO_CHAR(PCPRODUT.CODPROD) AND ROWNUM = 1),'0'),',','.')) FATOR
          ,CASE WHEN NVL(PCPRODUT.QTUNIT,0) > 0 THEN NVL(PCPRODUT.QTUNIT,0) ELSE 1 END QTUNIT
          ,CASE WHEN NVL(PCPRODUT.QTUNITCX,0) > 0 THEN NVL(PCPRODUT.QTUNITCX,0) ELSE 1 END QTUNITCX
          ,4 TIPOSELECT
          ,PCPEDC.ORIGEMPED
          ,PCPEDC.NUMPEDRCA
          ,PCPEDC.NUMPEDMKTPLACE
          ,PCPEDC.NUMPEDWEB
      FROM PCNFENT
          ,PCMOV
          ,PCPRODUT
          ,PCFORNEC
          ,PCESTCOM
          ,PCNFSAID
          ,PCPEDC
    WHERE PCNFENT.NUMTRANSENT = PCMOV.NUMTRANSENT
      AND PCNFENT.NUMNOTA = PCMOV.NUMNOTA
      AND PCPRODUT.CODPROD = PCMOV.CODPROD
      AND PCFORNEC.CODFORNEC = PCPRODUT.CODFORNEC
      AND PCESTCOM.NUMTRANSENT = PCNFENT.NUMTRANSENT
      AND NVL(PCESTCOM.NUMTRANSVENDA,0) > 0
      AND PCESTCOM.NUMTRANSVENDA = PCNFSAID.NUMTRANSVENDA
      AND PCNFSAID.NUMTRANSVENDA = PCPEDC.NUMTRANSVENDA
      AND PCNFSAID.CONDVENDA NOT IN (13,98,99,4,10,0,20,8)
      AND PCNFENT.ESPECIE = 'NF'
      AND PCNFSAID.DTDENEGADA IS NULL
      AND NVL(PCPRODUT.TIPOMERC,'XX') NOT IN ('CB','PB')
      AND PCNFENT.TIPODESCARGA IN ('6','8','T','C')
      AND PCNFENT.CODFISCAL IN (131,132,231,232,199,299)
      AND PCMOV.DTCANCEL IS NULL
      AND PCMOV.CODOPER = 'ED'
      AND NVL(PCNFENT.OBS,'XX') <> 'NF CANCELADA'
      AND NVL(PCPRODUT.OBS,'XX') NOT IN ('TR')
      AND PCFORNEC.CODFORNEC IN (SELECT f.CODFORNEC FROM PCFORNEC f WHERE f.CODFORNECPRINC = :principal)
      AND NVL(PCMOV.CODFILIALNF,PCMOV.CODFILIAL) IN (:branch)
      AND PCMOV.DTMOV    BETWEEN :startDate AND :endDate
      AND PCNFENT.DTENT  BETWEEN :startDate AND :endDate
    -------------------------------------------------------------
           ) VIEWS
     WHERE PCFILIAL.CODIGO = VIEWS.CODFILIALNF
       AND CLI.CODCLI = VIEWS.CODCLI
       AND PCPRACA.CODPRACA = CLI.CODPRACA
       AND CLI.CODCIDADE = PCCIDADE.CODCIDADE(+)
