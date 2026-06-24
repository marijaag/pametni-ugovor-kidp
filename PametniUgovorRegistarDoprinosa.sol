// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Registar Open-Source Doprinosa sa Multi-Maintainer Odobrenjem 
/// @notice Vise maintainera glasa za potvrdu ili odbijanje doprinosa na projektu.
///         Super-admin upravlja zivotnim ciklusom projekata i sastavom maintainera,
///         a na mantainerima je da li odobriti/odbiti doprinos, kroz dostizanje kvoruma.
contract RegistarDoprinosa {

    address public superAdmin;
    uint256 public brojacProjekata;
    uint256 public brojacDoprinosa;

    struct Projekat {
        uint256 id;
        string naziv;
        uint256 potrebnaOdobrenja; 
        bool aktivan;
    }

    struct Doprinos {
        uint256 id;
        uint256 projekatId;
        address developer;
        string developerIme;
        string opis;
        uint256 datumPrijave;
        uint256 datumPotvrde;
        uint256 brojOdobrenja;    
        Status status;
    }

    enum Status { NA_CEKANJU, POTVRDJEN, ODBIJEN }

    /// MAPIRANJE

    mapping(uint256 => Projekat) public projekti;
    mapping(uint256 => Doprinos) public doprinosi;
    mapping(address => uint256[]) public doprinosiDevelopera;
    mapping(uint256 => uint256[]) public doprinosiProjekta;

    /// @notice projekatId => (adresa => da li je trenutno aktivan maintainer)
    mapping(uint256 => mapping(address => bool)) public isMaintainer;

    /// @notice projekatId => istorija svih adresa koje su ikad bile maintaineri
    mapping(uint256 => address[]) private maintaineriIstorijaProjekta;
    mapping(uint256 => mapping(address => bool)) private upisanUIstoriju;

    /// @notice doprinosId => (adresa maintainera => da li je vec glasao "za")
    mapping(uint256 => mapping(address => bool)) public vecOdobrio;

    /// @notice doprinosId => (adresa maintainera => da li je vec glasao "protiv")
    mapping(uint256 => mapping(address => bool)) public vecOdbio;

    /// @notice doprinosId => broj trenutno sakupljenih glasova "protiv"
    mapping(uint256 => uint256) public brojOdbijanja;

    ///EVENTI

    event ProjekatDodan(uint256 indexed projekatId, string naziv, uint256 potrebnaOdobrenja, address[] maintaineri);
    event ProjekatDeaktiviran(uint256 indexed projekatId);

    event MaintainerDodat(uint256 indexed projekatId, address indexed maintainer);
    event MaintainerUklonjen(uint256 indexed projekatId, address indexed maintainer);
    event PragOdobrenjaPromenjen(uint256 indexed projekatId, uint256 noviPrag);

    event DoprinosPrijavljen(uint256 indexed doprinosId, uint256 indexed projekatId, address indexed developer);

    event MaintainerOdobrio(uint256 indexed doprinosId, address indexed maintainer, uint256 trenutniBrojGlasova);
    event MaintainerOdbio(uint256 indexed doprinosId, address indexed maintainer, uint256 trenutniBrojGlasova);

    event DoprinosPotvrdjen(uint256 indexed doprinosId, address indexed developer);
    event DoprinosOdbijen(uint256 indexed doprinosId, address indexed developer);

    ///  MODIFIKATORI

    modifier samoSuperAdmin() {
        require(msg.sender == superAdmin, "Samo super-admin moze ovo!");
        _;
    }

    modifier samoMaintainer(uint256 _projekatId) {
        require(isMaintainer[_projekatId][msg.sender], "Samo maintainer ovog projekta moze ovo!");
        _;
    }

    modifier projekatPostoji(uint256 _id) {
        require(_id > 0 && _id <= brojacProjekata, "Projekat ne postoji!");
        _;
    }

    modifier doprinosPostoji(uint256 _id) {
        require(_id > 0 && _id <= brojacDoprinosa, "Doprinos ne postoji!");
        _;
    }
    //  KONSTRUKTORI

    constructor() {
        superAdmin = msg.sender;
    }

    //  INTERNE POMOCNE FUNKCIJE

    /// @dev Broji koliko adresa iz istorije maintainera je TRENUTNO aktivno.
    function _brojAktivnihMaintainera(uint256 _projekatId) internal view returns (uint256) {
        address[] storage istorija = maintaineriIstorijaProjekta[_projekatId];
        uint256 broj = 0;
        for (uint256 i = 0; i < istorija.length; i++) {
            if (isMaintainer[_projekatId][istorija[i]]) {
                broj++;
            }
        }
        return broj;
    }

    /// @dev Dodaje maintainera istoriju
    function _upisiMaintainera(uint256 _projekatId, address _maintainer) internal {
        require(_maintainer != address(0), "Nevalidna adresa maintainera!");
        require(!isMaintainer[_projekatId][_maintainer], "Vec je maintainer!");

        isMaintainer[_projekatId][_maintainer] = true;

        if (!upisanUIstoriju[_projekatId][_maintainer]) {
            maintaineriIstorijaProjekta[_projekatId].push(_maintainer);
            upisanUIstoriju[_projekatId][_maintainer] = true;
        }
    }


    ///  FUNKCIJE ZA SUPER ADMINA

    /// @notice Super-admin dodaje projekat, definise pocetni skup maintainera i prag odobrenja
    /// @dev Prag se poredi sa brojem maintainera (obezbeđeno je da nema duplih unosa)
    function dodajProjekat(
        string memory _naziv,
        address[] memory _maintaineri,
        uint256 _potrebnaOdobrenja
    ) external samoSuperAdmin {
        require(bytes(_naziv).length > 0, "Naziv ne sme biti prazan!");
        require(_potrebnaOdobrenja > 0, "Prag odobrenja mora biti veci od 0!");

        brojacProjekata++;
        uint256 projekatId = brojacProjekata;

        projekti[projekatId] = Projekat({
            id: projekatId,
            naziv: _naziv,
            potrebnaOdobrenja: _potrebnaOdobrenja,
            aktivan: true
        });

        for (uint256 i = 0; i < _maintaineri.length; i++) {
            require(_maintaineri[i] != address(0), "Nevalidna adresa maintainera!");
            if (!isMaintainer[projekatId][_maintaineri[i]]) {
                _upisiMaintainera(projekatId, _maintaineri[i]);
            }
        }

        require(
            _brojAktivnihMaintainera(projekatId) >= _potrebnaOdobrenja,
            "Nema dovoljno jedinstvenih maintainera za izabrani prag!"
        );

        emit ProjekatDodan(projekatId, _naziv, _potrebnaOdobrenja, _maintaineri);
    }

    /// @notice Super-admin dodaje novog maintainera na postojeci projekat
    function dodajMaintainera(uint256 _projekatId, address _noviMaintainer)
        external
        samoSuperAdmin
        projekatPostoji(_projekatId)
    {
        _upisiMaintainera(_projekatId, _noviMaintainer);
        emit MaintainerDodat(_projekatId, _noviMaintainer);
    }

    /// @notice Super-admin uklanja maintainera sa projekta, ali ne dozvoljava uklanjanje ako bi preostali broj aktivnih
    ///      maintainera pao ispod trenutnog praga odobrenja (sprecava da kvorum postane nedostizan)
    function ukloniMaintainera(uint256 _projekatId, address _maintainer)
        external
        samoSuperAdmin
        projekatPostoji(_projekatId)
    {
        require(isMaintainer[_projekatId][_maintainer], "Nije maintainer!");
        require(
            _brojAktivnihMaintainera(_projekatId) - 1 >= projekti[_projekatId].potrebnaOdobrenja,
            "Uklanjanje bi onemogucilo dostizanje praga odobrenja! Prvo je potrebno sniziti prag."
        );

        isMaintainer[_projekatId][_maintainer] = false;
        emit MaintainerUklonjen(_projekatId, _maintainer);
    }

    /// @notice Super-admin menja prag potrebnih odobrenja za projekat
    /// @dev Ne moze se postaviti prag veci od trenutnog broja aktivnih maintainera.
    function promeniPragOdobrenja(uint256 _projekatId, uint256 _noviPrag)
        external
        samoSuperAdmin
        projekatPostoji(_projekatId)
    {
        require(_noviPrag > 0, "Prag mora biti veci od 0!");
        require(
            _brojAktivnihMaintainera(_projekatId) >= _noviPrag,
            "Nema dovoljno aktivnih maintainera za ovaj prag!"
        );

        projekti[_projekatId].potrebnaOdobrenja = _noviPrag;
        emit PragOdobrenjaPromenjen(_projekatId, _noviPrag);
    }

    function deaktivirajProjekat(uint256 _projekatId) external samoSuperAdmin projekatPostoji(_projekatId) {
        require(projekti[_projekatId].aktivan, "Projekat je vec neaktivan!");
        projekti[_projekatId].aktivan = false;
        emit ProjekatDeaktiviran(_projekatId);
    }

    function promeniSuperAdmina(address _novi) external samoSuperAdmin {
        require(_novi != address(0), "Nevalidna adresa!");
        superAdmin = _novi;
    }

    //-  FUNKCIJE — DEVELOPER

    function prijaviDoprinos(
        uint256 _projekatId,
        string memory _ime,
        string memory _opis
    ) external projekatPostoji(_projekatId) {
        require(projekti[_projekatId].aktivan, "Projekat nije aktivan!");
        require(bytes(_ime).length > 0, "Ime ne sme biti prazno!");
        require(bytes(_opis).length > 0, "Opis ne sme biti prazan!");

        brojacDoprinosa++;

        doprinosi[brojacDoprinosa] = Doprinos({
            id: brojacDoprinosa,
            projekatId: _projekatId,
            developer: msg.sender,
            developerIme: _ime,
            opis: _opis,
            datumPrijave: block.timestamp,
            datumPotvrde: 0,
            brojOdobrenja: 0,
            status: Status.NA_CEKANJU
        });

        doprinosiDevelopera[msg.sender].push(brojacDoprinosa);
        doprinosiProjekta[_projekatId].push(brojacDoprinosa);

        emit DoprinosPrijavljen(brojacDoprinosa, _projekatId, msg.sender);
    }

    //  FUNKCIJE — MAINTAINERI

    /// @notice Maintainer glasa za odredjeni doprinos
    function odobriDoprinos(uint256 _doprinosId)
        external
        doprinosPostoji(_doprinosId)
        samoMaintainer(doprinosi[_doprinosId].projekatId)
    {
        Doprinos storage d = doprinosi[_doprinosId];
        require(d.status == Status.NA_CEKANJU, "Doprinos je vec obradjen!");
        require(!vecOdobrio[_doprinosId][msg.sender] && !vecOdbio[_doprinosId][msg.sender], "Vec ste glasali za ovaj doprinos!");

        vecOdobrio[_doprinosId][msg.sender] = true;
        d.brojOdobrenja++;

        emit MaintainerOdobrio(_doprinosId, msg.sender, d.brojOdobrenja);

        if (d.brojOdobrenja >= projekti[d.projekatId].potrebnaOdobrenja) {
            d.status = Status.POTVRDJEN;
            d.datumPotvrde = block.timestamp;
            emit DoprinosPotvrdjen(_doprinosId, d.developer);
        }
    }

    /// @notice Maintainer glasa protiv odredjenog doprinosa
    /// @dev Odbijanje zahteva kvorum, isto kao i odobrenje
    function odbijDoprinos(uint256 _doprinosId)
        external
        doprinosPostoji(_doprinosId)
        samoMaintainer(doprinosi[_doprinosId].projekatId)
    {
        Doprinos storage d = doprinosi[_doprinosId];
        require(d.status == Status.NA_CEKANJU, "Doprinos je vec obradjen!");
        require(!vecOdobrio[_doprinosId][msg.sender] && !vecOdbio[_doprinosId][msg.sender], "Vec ste glasali za ovaj doprinos!");

        vecOdbio[_doprinosId][msg.sender] = true;
        brojOdbijanja[_doprinosId]++;

        emit MaintainerOdbio(_doprinosId, msg.sender, brojOdbijanja[_doprinosId]);

        if (brojOdbijanja[_doprinosId] >= projekti[d.projekatId].potrebnaOdobrenja) {
            d.status = Status.ODBIJEN;
            emit DoprinosOdbijen(_doprinosId, d.developer);
        }
    }

    //  GETTER FUNKCIJE

    function getProjekat(uint256 _projekatId)
        external
        view
        projekatPostoji(_projekatId)
        returns (
            string memory naziv,
            uint256 potrebnaOdobrenja,
            bool aktivan
        )
    {
        Projekat memory p = projekti[_projekatId];
        return (p.naziv, p.potrebnaOdobrenja, p.aktivan);
    }

    /// @notice Vraca listu trenutno aktivnih maintainera za projekat
    function getMaintaineriProjekta(uint256 _projekatId)
        external
        view
        projekatPostoji(_projekatId)
        returns (address[] memory)
    {
        address[] storage istorija = maintaineriIstorijaProjekta[_projekatId];
        uint256 brojAktivnih = _brojAktivnihMaintainera(_projekatId);

        address[] memory aktivni = new address[](brojAktivnih);
        uint256 j = 0;
        for (uint256 i = 0; i < istorija.length; i++) {
            if (isMaintainer[_projekatId][istorija[i]]) {
                aktivni[j] = istorija[i];
                j++;
            }
        }
        return aktivni;
    }

    function getDoprinos(uint256 _doprinosId)
        external
        view
        doprinosPostoji(_doprinosId)
         returns (Doprinos memory doprinos, uint256 brojOdbijanjaTrenutno)
{
        return (
            doprinosi[_doprinosId],
            brojOdbijanja[_doprinosId]
        );
    }

    function getDoprinosiDevelopera(address _developer)
        external
        view
        returns (uint256[] memory)
    {
        return doprinosiDevelopera[_developer];
    }

    function getDoprinosiProjekta(uint256 _projekatId)
        external
        view
        projekatPostoji(_projekatId)
        returns (uint256[] memory)
    {
        return doprinosiProjekta[_projekatId];
    }

    function jePotvrdjeno(uint256 _doprinosId)
        external
        view
        doprinosPostoji(_doprinosId)
        returns (bool)
    {
        return doprinosi[_doprinosId].status == Status.POTVRDJEN;
    }
}
