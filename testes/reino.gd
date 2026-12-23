extends Node
## Confere a geografia: tamanho das estradas, ladeiras, pontes e velocidade das contas.
## Uso: godot --headless res://testes/reino.tscn

func _ready() -> void:
	Terreno.preparar()
	var t=Time.get_ticks_usec(); 
	for i in 5000: Terreno.altura(Vector2(randf_range(-2300,2300),randf_range(-2300,2300)))
	print("altura us ", (Time.get_ticks_usec()-t)/5000.0)
	t=Time.get_ticks_usec()
	var l=Lugares.escolher(); print("lugares ", l.size(), " ms ", (Time.get_ticks_usec()-t)/1000)
	for x in l: Terreno.aplainar(x.centro,x.raio)
	for perto in [true,false]:
		for c in [Vector2i(0,18),Vector2i(1,12)]:
			t=Time.get_ticks_usec(); var d={}; Pedacos._calcular(c,perto,1.0,d); print("pedaco ",perto," ms ",(Time.get_ticks_usec()-t)/1000.0," arvores ",d.cartelas.size()/20)
	var nomes=["R-B","B-L","B-C","L-K","B-T","C-T","K-x"]; var i=0
	for c in Regioes.estradas():
		var s=0.0; var pior=0.0
		for k in c.size()-1:
			s+=c[k].distance_to(c[k+1])
			var n=int(c[k].distance_to(c[k+1])/4)
			for j in n:
				var a=Terreno.altura(c[k].lerp(c[k+1],float(j)/n)); var b=Terreno.altura(c[k].lerp(c[k+1],float(j+1)/n)); pior=maxf(pior,absf(a-b)/4)
		print(nomes[i]," ",int(s)," m  inclinacao max ",snappedf(rad_to_deg(atan(pior)),1)); i+=1
	for p in [[60,400],[1400,0]]:
		var r=[]
		for dz in range(-60,61,6): r.append(snappedf(Terreno.altura(Vector2(p[0],p[1]+dz)),0.1))
		print("ponte ",r)
	for f in Regioes.FOGUEIRAS: if Terreno.margem(f)<3 or Terreno.distancia_da_estrada(f)<2.5: print("fogueira ruim ",f, Terreno.margem(f)," ",Terreno.distancia_da_estrada(f))
	for f in Regioes.INIMIGOS: if Terreno.altura(f[1])<0.3: print("na agua ",f)
	for reg in Regioes.LISTA: print(reg.nome, " ", snappedf(Terreno.altura(reg.centro),0.1))
	var hs=[]
	for q in 4000: hs.append(Terreno.altura(Vector2.from_angle(randf()*TAU)*randf()*2200))
	hs.sort(); print("alturas ", [hs[40],hs[1000],hs[2000],hs[3000],hs[3960]])
	print("grupos ", Regioes.povoar_estradas().size(), " guardas ", Lugares.guardas(l).size())
	get_tree().quit()
