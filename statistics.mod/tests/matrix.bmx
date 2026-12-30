SuperStrict
Framework BRL.StandardIO
Import Math.Statistics
Import BRL.Math

Function Check(ok:Int,why:String)
	If Not ok Then Throw why
End Function

Local missing:Double=Sqr(-1.0)
Local a:Double[]=[1.0,2.0,3.0,4.0]
Local matrix:Double[][]=CorrelationMatrix([a,[4.0,missing,2.0,1.0],[0.0,1.0,1.0,0.0],[5.0,5.0,5.0,5.0]])
Check(matrix.Length=4 And matrix[0][0]=1 And Abs(matrix[0][1]+1)<1e-12 And matrix[1][0]=matrix[0][1],"negative correlation and symmetry")
Check(Abs(matrix[0][2])<1e-12 And IsNan(matrix[3][3]) And IsNan(matrix[2][3]),"constant and uncorrelated")
Check(IsNan(PearsonCorrelation([missing,1.0],[1.0,2.0])),"insufficient pairs")
Check(Abs(PearsonCorrelation([1e14,1e14+1,1e14+2],[-1e308,0.0,1e308])-1)<1e-12,"scaled correlation")
Check(Abs(PearsonCorrelation(a,[1.0,3.0,2.0,4.0])-0.8)<1e-12,"partial correlation")
Local bins:Double[][]=Histogram2D([0.0,1.0,1.0,3.0,4.0,missing],[0.0,0.0,2.0,4.0,1.0,2.0],[0.0,1.0,3.0],[0.0,2.0,3.0,4.0])
Check(bins.Length=3 And bins[0].Length=2 And bins[0][0]=1 And bins[0][1]=1 And bins[1][1]=1 And bins[2][1]=1 And bins[1][0]=0,"paired bin edges")
Local failed:Int
Try
	CorrelationMatrix([a,[1.0]])
Catch problem:String
	failed=True
End Try
Check(failed,"mismatched variables")
Print "Matrix statistics checks passed"
