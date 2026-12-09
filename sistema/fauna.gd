extends RefCounted

## Fichas dos animais resgatados (usadas na Fase 5 e depois na triagem).
## nome do nó no mapa -> dados

const FERRAMENTAS := {"rede": "Rede (E)", "laco": "Laço (C)"}

const ANIMAIS := {
	"Capivara": {"nome": "Capivara", "cientifico": "Hydrochoerus hydrochaeris", "ferramenta": "laco", "pontos": 30,
		"texto": "O maior roedor do mundo. Vive perto da água e nada muito bem."},
	"Veado": {"nome": "Veado-catingueiro", "cientifico": "Mazama gouazoubira", "ferramenta": "laco", "pontos": 40,
		"texto": "Muito assustado: precisa ser pego com calma e cuidado."},
	"Raposa": {"nome": "Graxaim", "cientifico": "Cerdocyon thous", "ferramenta": "laco", "pontos": 40,
		"texto": "Também chamado de cachorro-do-mato. Come frutas, insetos e pequenos animais."},
	"Jaguatirica": {"nome": "Jaguatirica", "cientifico": "Leopardus pardalis", "ferramenta": "laco", "pontos": 80,
		"texto": "Felino raro e ameaçado de extinção. Perdeu boa parte da mata onde vivia."},
	"Coelho": {"nome": "Tapiti", "cientifico": "Sylvilagus brasiliensis", "ferramenta": "rede", "pontos": 20,
		"texto": "O tapiti é o coelho nativo do Brasil. Pequeno e rápido."},
	"Tartaruga": {"nome": "Cágado", "cientifico": "Phrynops geoffroanus", "ferramenta": "rede", "pontos": 20,
		"texto": "Vive em rios e lagoas. Com a água subindo, perdeu as margens onde botava os ovos."},
	"Sapo": {"nome": "Sapo-cururu", "cientifico": "Rhinella diptycha", "ferramenta": "rede", "pontos": 10,
		"texto": "Come muitos insetos e ajuda a controlar pragas."},
	"Cachorro": {"nome": "Cachorro", "cientifico": "Canis familiaris", "ferramenta": "laco", "pontos": 20,
		"texto": "Animais domésticos também ficaram para trás quando as famílias saíram."},
	"Gato": {"nome": "Gato", "cientifico": "Felis catus", "ferramenta": "rede", "pontos": 20,
		"texto": "Subiu no telhado para fugir da água. Animal doméstico deixado para trás."},
	"Corvo": {"nome": "Gralha", "cientifico": "Cyanocorax chrysops", "ferramenta": "rede", "pontos": 20,
		"texto": "Ave da região. Com as asas encharcadas pela chuva, não conseguia voar longe."},
	"Porco": {"nome": "Porco", "cientifico": "Sus scrofa", "ferramenta": "laco", "pontos": 20,
		"texto": "Criação de alguma família que precisou sair às pressas."},
}
