-- Two fictional invitational XIs. The sections describe an original
-- silhouette and a small continuous surface field, not a reskinned roster ID.
local sculpt = require(script.Parent.PortraitSculpt)
local retro = {}
local function player(id, ...)
	assert(not retro[id], id)
	retro[id] = sculpt(id, ...)
end
-- stylua: ignore start
-- Name, origin, stature, pigments and groom followed by the facial landmarks.
player("V90-01","René Vallois","France",191,86,"D29A77","523524",5,"8",122,115,40,"classic",1,3,2,16,15,12,12,10,12,12,13,9)
player("V90-02","Tito Veras","Brésil",174,72,"995C3E","261914",1,"3",92,110,15,"lowTaper",1,1,4,9,12,10,14,12,10,15,14,15)
player("V90-03","Joris Dalm","Pays-Bas",189,84,"D59F7B","A47745",6,"m",112,113,-32,"classic",2,2,3,15,15,10,10,11,13,10,11,9)
player("V90-04","Sékou Navel","Sénégal",186,82,"734634","191313",1,"b",52,90,4,"classic",4,3,3,15,13,11,13,12,15,16,14,17)
player("V90-05","Arno Luceri","Italie",180,73,"C78D68","312219",2,"l",130,101,-28,"classic",2,1,4,13,14,14,10,9,11,9,13,10)
player("V90-06","Mauro Brial","Argentine",178,76,"C09677","2A201D",3,"4",116,113,13,"classic",1,3,5,10,13,10,16,13,9,11,14,10)
player("V90-07","Eliott Sablon","France",184,76,"B67F5E","30221D",2,"7",112,105,82,"classic",1,1,4,14,10,14,11,8,13,11,11,10)
player("V90-08","Dante Solari","Uruguay",175,71,"D29E79","392921",4,"9",135,112,-45,"classic",2,2,2,13,8,12,15,11,9,9,14,12)
player("V90-09","Rico Valmar","Espagne",173,68,"BD8060","211919",2,"w",113,105,32,"classic",4,2,5,14,10,10,9,13,11,9,11,10)
player("V90-10","Ama Diallo","Sénégal",186,83,"814830","1E1513",1,"q",116,105,22,"lowTaper",2,3,2,14,14,12,12,10,13,14,15,14)
player("V90-11","Sven Volker","Allemagne",181,74,"DAA180","B28B60",5,"f",112,106,65,"classic",1,1,3,10,15,12,11,9,13,11,12,8)
player("V00-01","Elias Torven","Suède",194,88,"D4A485","7B5639",4,"k",109,97,-47,"classic",3,3,3,16,13,15,10,11,9,10,13,8)
player("V00-02","Ismaïl Rami","Maroc",178,70,"BD8158","211A18",2,"1",64,91,-8,"lowFade",2,2,3,11,10,10,14,14,11,11,13,13)
player("V00-03","Benoît Morestel","France",188,84,"B07958","2B1F17",3,"5",79,92,55,"midFade",2,1,4,13,16,14,12,11,10,12,14,11)
player("V00-04","Iago Paredal","Espagne",187,81,"D39975","633D2B",2,"l",124,93,33,"classic",2,2,4,15,12,11,14,10,13,9,14,9)
player("V00-05","Raúl Cortésa","Mexique",174,71,"AD7356","261916",2,"6",79,93,75,"lowTaper",4,3,4,9,12,13,13,9,12,12,11,13)
player("V00-06","Martin Keel","Angleterre",182,78,"DBA381","784029",5,"b",59,95,-5,"classic",1,1,2,13,13,9,11,9,11,13,9,8)
player("V00-07","Sol Nery","Brésil",176,70,"97583E","241A17",1,"p",98,101,33,"lowTaper",4,2,6,11,13,11,14,12,11,16,13,15)
player("V00-08","Tomaso Doria","Italie",179,74,"D19772","422A22",3,"m",112,107,48,"classic",1,1,5,12,11,11,10,10,14,11,11,11)
player("V00-09","Nilo Ventura","Portugal",174,70,"BC805B","30211C",3,"8",99,99,-53,"lowTaper",2,2,2,14,9,12,15,13,12,12,15,10)
player("V00-10","Karl Dalen","Pays-Bas",188,82,"704431","211815",2,"t",119,113,-18,"classic",4,2,3,13,15,11,14,10,13,16,16,16)
player("V00-11","Kei Okura","Japon",177,70,"CF9873","553522",2,"w",107,108,38,"classic",2,2,2,11,10,14,12,8,13,10,12,11)
-- stylua: ignore end
return table.freeze(retro)
